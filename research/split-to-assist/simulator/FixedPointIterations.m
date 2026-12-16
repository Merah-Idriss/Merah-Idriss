function sol = FixedPointIterations(net,ue,ch,p,cfg)
%FIXEDPOINTITERATIONS One outer loop for every omega/precoder/activity choice.
% Converged columns freeze. Capped convergence and queue stability are distinct.
phy=preparePHY(net,ue,ch,p,cfg);
activityBoundFcn=@workloadActivityBounds;
if isfield(p,'activity') && strcmp(p.activity.upperBound,'quiet_input')
    activityBoundFcn=@quietInputActivityBounds;
end
K=numel(cfg); T=numel(net.isBS); L=phy.links.n;
theta=p.fp.initialLoad*ones(T,K);
txUsed=(phy.links.map*double(phy.links.fraction>0))>0;
theta(~txUsed)=0;
% A workload bound depends on the capacities it helps determine. Iterate
% its per-link coefficients jointly with the transmitter loads, rather than
% recomputing a coefficient from stale capacities inside evaluatePHY.
workloadColumns=false(1,K);
if isfield(p,'activity') && isfield(p.activity,'upperBound') && ...
        any(strcmp(p.activity.upperBound,{'workload','quiet_input'}))
    workloadColumns=strcmp({cfg.activity},'upper');
end
hasWorkload=any(workloadColumns);
activityMask=[];
proposedActivity=[];
workloadStable=[];
if hasWorkload
    proposedActivity=zeros(L,K);
    workloadStable=false(L,K);
    activityMask=(phy.links.partner>0) & (phy.links.fraction>0) & ...
        (workloadColumns & [cfg.mode]==2);
    phy.workloadActivity=zeros(L,K);
    phy.workloadActivity(activityMask)=1;
end
cap=1-p.fp.stabilityMargin;
active=true(1,K); converged=false(1,K);
iterations=zeros(1,K); residual=inf(1,K); raw=zeros(T,K);
loadResidual=inf(1,K); activityResidual=zeros(1,K);
C=zeros(L,K);
history=nan(p.fp.maxIterations,K,'single');
for iter=1:p.fp.maxIterations
    ids=find(active);
    % MF: tensor and matrix operations batch ALL same-mode configurations.
    for mode=unique([cfg.mode])
        group=ids(strcmp({cfg(ids).precoder},'MF') & [cfg(ids).mode]==mode);
        for b=1:p.compute.scenarioBatchSize:numel(group)
            kk=group(b:min(b+p.compute.scenarioBatchSize-1,end));
            C(:,kk)=evaluatePHY(phy.MFgains{mode},theta(:,kk),cfg,kk,phy,ue,p);
        end
    end
    % A changing statistical beam needs its own load-weighted covariance solve.
    stat=ids(strcmp({cfg(ids).precoder},'statistical'));
    for mode=unique([cfg.mode])
        group=stat([cfg(stat).mode]==mode);
        if isempty(group), continue; end
        if strcmp(p.statistical.activityWeights,'reference')
            stateIndex=ones(numel(group),1); nStates=1;
        else
            % Equal load states (notably initial/endpoints) share one beam solve.
            [~,~,stateIndex]=unique(theta(:,group)','rows');
            nStates=max(stateIndex);
        end
        if strcmp(p.statistical.activityWeights,'reference')
            gains=phy.statFixedGains{mode};
            for b=1:p.compute.scenarioBatchSize:numel(group)
                kk=group(b:min(b+p.compute.scenarioBatchSize-1,end));
                C(:,kk)=evaluatePHY(gains,theta(:,kk),cfg,kk,phy,ue,p);
            end
            continue
        end
        % Batch distinct covariance states instead of solving them serially.
        % A page budget avoids a huge UE x MC x TX x160 interference tensor.
        bytes=8; if strcmp(p.compute.precision,'single'), bytes=4; end
        bytesPerPage=max(1,(ue.n*p.N_MC*T+L*p.N_MC)*bytes);
        memoryPages=max(1,floor(p.compute.maxGainBatchMB*1024^2/bytesPerPage));
        batchSize=min([p.compute.precoderBatchSize,p.compute.scenarioBatchSize,memoryPages]);
        for first=1:batchSize:nStates
            states=first:min(first+batchSize-1,nStates);
            representatives=zeros(1,numel(states));
            for j=1:numel(states)
                representatives(j)=group(find(stateIndex==states(j),1,'first'));
            end
            allGains=computeLinkGainsBatch(net,ue,ch,p,phy,mode,theta(:,representatives));
            positions=find(ismember(stateIndex,states));
            for b=1:batchSize:numel(positions)
                pos=positions(b:min(b+batchSize-1,end)); kk=group(pos);
                pages=stateIndex(pos)-first+1;
                if all(pages==pages(1))
                    gains.signal=allGains.signal(:,:,pages(1));
                    gains.interference=allGains.interference(:,:,pages(1));
                else
                    gains.signal=allGains.signal(:,:,pages);
                    gains.interference=allGains.interference(:,:,pages);
                end
                C(:,kk)=evaluatePHY(gains,theta(:,kk),cfg,kk,phy,ue,p);
            end
        end
    end
    fraction=phy.links.fraction(:,ids);
    airtime=zeros(size(fraction)); positive=fraction>0;
    rates=C(:,ids);
    airtime(positive)=fraction(positive)./rates(positive);
    raw(:,ids)=p.traffic.rho_d*(phy.links.map*(phy.links.areaWeight.*airtime));
    proposal=min(cap,raw(:,ids));
    loadResidual(ids)=max(abs(proposal-theta(:,ids)),[],1);
    if hasWorkload
        wk=ids(workloadColumns(ids));
        if ~isempty(wk)
            [proposedActivity(:,wk),boundInfo]=...
                activityBoundFcn(phy.links,C(:,wk),p,wk);
            workloadStable(:,wk)=boundInfo.stable;
            difference=abs(proposedActivity(:,wk)-phy.workloadActivity(:,wk));
            difference(~activityMask(:,wk))=0;
            activityResidual(wk)=max(difference,[],1);
        end
    end
    residual(ids)=max(loadResidual(ids),activityResidual(ids));
    history(iter,ids)=single(residual(ids));
    done=residual(ids)<=p.fp.tolerance;
    freeze=ids(done); moving=ids(~done);
    % Freeze CURRENT evaluated iterate, so stored C and theta are consistent.
    converged(freeze)=true; iterations(freeze)=iter; active(freeze)=false;
    if isempty(moving), break; end
    theta(:,moving)=(1-p.fp.damping)*theta(:,moving)+...
        p.fp.damping*proposal(:,~done);
    if hasWorkload
        wk=moving(workloadColumns(moving));
        if ~isempty(wk)
            current=phy.workloadActivity(:,wk);
            next=(1-p.fp.damping)*current+...
                p.fp.damping*proposedActivity(:,wk);
            mask=activityMask(:,wk);
            current(mask)=next(mask);
            phy.workloadActivity(:,wk)=current;
        end
    end
end
% Re-evaluate unconverged final iterates (last update happened after evaluation).
for k=find(active)
    if strcmp(cfg(k).precoder,'MF')
        gains=phy.MFgains{cfg(k).mode};
    else
        gains=computeLinkGains(net,ue,ch,p,phy,cfg(k).mode,'statistical',theta(:,k));
    end
    C(:,k)=evaluatePHY(gains,theta(:,k),cfg,k,phy,ue,p);
    z=phy.links.fraction(:,k); work=zeros(L,1); use=z>0;
    work(use)=z(use)./C(use,k);
    raw(:,k)=p.traffic.rho_d*(phy.links.map*(phy.links.areaWeight.*work));
    loadResidual(k)=max(abs(min(cap,raw(:,k))-theta(:,k)));
    if workloadColumns(k)
        [proposedActivity(:,k),boundInfo]=...
            activityBoundFcn(phy.links,C(:,k),p,k);
        workloadStable(:,k)=boundInfo.stable;
        difference=abs(proposedActivity(:,k)-phy.workloadActivity(:,k));
        difference(~activityMask(:,k))=0;
        activityResidual(k)=max(difference);
    end
    residual(k)=max(loadResidual(k),activityResidual(k));
    iterations(k)=p.fp.maxIterations;
    converged(k)=residual(k)<=p.fp.tolerance;
end
rawResidual=max(abs(raw-theta),[],1);
feasible=converged & all(raw<=cap+10*eps,1) & ...
    rawResidual<=p.fp.tolerance & activityResidual<=p.fp.tolerance;
sol=struct('theta',theta,'capacity',C,'offeredLoad',raw,'converged',converged,...
    'feasible',feasible,'iterations',iterations,'cappedResidual',loadResidual,...
    'activityResidual',activityResidual,'jointResidual',residual,...
    'rawJointResidual',max(rawResidual,activityResidual),...
    'rawResidual',rawResidual,'history',history(1:iter,:),'links',phy.links,...
    'exterior',phy.exteriorInfo);
if isfield(phy,'requestRate')
    sol.requestRate=phy.requestRate;
    sol.partnerRequestRatio=phy.partnerRequestRatio;
end
if hasWorkload
    % At physical endpoints evaluatePHY uses marginal partner activity,
    % not the unused coefficient state. Save the actually applied values.
    applied=phy.workloadActivity;
    endpoint=find(workloadColumns & [cfg.mode]~=2);
    paired=find(phy.links.partner>0);
    applied(paired,endpoint)=theta(phy.links.partner(paired),endpoint);
    applied(~((phy.links.partner>0) & (phy.links.fraction>0) & workloadColumns))=0;
    sol.jointActivityMode=p.activity.upperBound;
    sol.jointActivity=applied;
    sol.workloadColumns=workloadColumns;
    sol.workloadActivity=applied;
    sol.workloadActivityProposed=proposedActivity;
    sol.workloadActivityMask=activityMask;
    sol.workloadActivityStable=workloadStable;
end
% Per-realization queue factors: never replace theta by its ensemble average.
R=(1-theta(phy.links.tx,:)).*C;
R(phy.links.fraction==0)=0;
sol.effectiveLinkRate=R;
sol.rates=fileRateMetrics(phy.links,R,ue.n,C);
sol.sinrSummary=finalSINRSummaries(net,ue,ch,p,cfg,phy,theta);
if p.compute.verbose
    fprintf('  %d/%d converged, %d/%d stable, max %d iterations\n',...
        sum(converged),K,sum(feasible),K,max(iterations));
end
end
