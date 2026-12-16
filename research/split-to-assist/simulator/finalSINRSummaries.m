function out = finalSINRSummaries(net,ue,ch,p,cfg,phy,theta)
%FINALSINRSUMMARIES Batched link CDFs and same-draw coverage diagnostics.
% The aggregate CDF pools POSITIVE serving BS/AP links; it never adds SINRs.
% Default 'perUE': every observed UE has equal total probability mass, shared
% equally between its positive serving links and uniformly over fading draws.
% 'perLink': every positive link/draw has equal mass. 'fractions': link mass is
% its file fraction (thus each UE again has equal total mass).
% allPositive/anyPositive are same-draw SINR events, not file-delay coverage.
% For the workload upper scenario, phy.workloadActivity is the same frozen
% joint iterate used to compute sol.capacity; never refresh it in this pass.
K=numel(cfg); F=p.N_MC; G=numel(p.metrics.sinrGridDB); L=phy.links.n;
out.cdf=nan(G,K,4);
out.linkNames={'BS','AP','assistedBS','aggregate'};
out.aggregateWeighting='perUE';
if isfield(p.metrics,'aggregateSINRWeighting')
    out.aggregateWeighting=p.metrics.aggregateSINRWeighting;
end
assert(any(strcmpi(out.aggregateWeighting,{'perUE','perLink','fractions'})),...
    'BSAP:AggregateSINRWeighting','Unknown aggregate SINR weighting.');
out.coverageNames={'BS','AP','assistedBS','allPositive','anyPositive','weighted'};
out.coverage=nan(K,numel(out.coverageNames));
if isfield(phy,'workloadActivity')
    out.activitySource='joint_workload_fixed_point';
end
out.nObserved=sum(ue.observe);
if out.nObserved==0, return; end
threshold=10^(p.metrics.sinrThresholdDB/10);
observed=find(ue.observe); observedRows=ue.observe(phy.links.ue);
baseMasks=[phy.links.isBS,~phy.links.isBS,...
    phy.links.isBS & phy.links.partner>0];
% Same grouping/page limits as the fixed-point solver. Shared MF gains and
% identical statistical covariance states are evaluated only once per batch.
bytes=8; if strcmp(p.compute.precision,'single'), bytes=4; end
bytesPerPage=max(1,(ue.n*F*numel(net.isBS)+L*F)*bytes);
memoryPages=max(1,floor(p.compute.maxGainBatchMB*1024^2/bytesPerPage));
statBatch=max(1,min([p.compute.precoderBatchSize,p.compute.scenarioBatchSize,memoryPages]));
for mode=unique([cfg.mode])
    group=find(strcmp({cfg.precoder},'MF') & [cfg.mode]==mode);
    for first=1:p.compute.scenarioBatchSize:numel(group)
        ids=group(first:min(first+p.compute.scenarioBatchSize-1,end));
        collect(phy.MFgains{mode},ids);
    end
    group=find(strcmp({cfg.precoder},'statistical') & [cfg.mode]==mode);
    if isempty(group), continue; end
    if strcmp(p.statistical.activityWeights,'reference')
        gains=phy.statFixedGains{mode};
        if isempty(gains)
            gains=computeLinkGains(net,ue,ch,p,phy,mode,'statistical',theta(:,group(1)));
        end
        for first=1:p.compute.scenarioBatchSize:numel(group)
            ids=group(first:min(first+p.compute.scenarioBatchSize-1,end));
            collect(gains,ids);
        end
    else
        [~,representatives,stateIndex]=unique(theta(:,group)','rows');
        representatives=group(representatives);
        for first=1:statBatch:numel(representatives)
            states=first:min(first+statBatch-1,numel(representatives));
            shared=computeLinkGainsBatch(net,ue,ch,p,phy,mode,theta(:,representatives(states)));
            positions=find(ismember(stateIndex,states));
            for start=1:statBatch:numel(positions)
                pos=positions(start:min(start+statBatch-1,end)); ids=group(pos);
                pages=stateIndex(pos)-first+1;
                if all(pages==pages(1)), pages=pages(1); end
                gains.signal=shared.signal(:,:,pages);
                gains.interference=shared.interference(:,:,pages);
                collect(gains,ids);
            end
        end
    end
end

    function collect(gains,ids)
        [~,S]=evaluatePHY(gains,theta(:,ids),cfg,ids,phy,ue,p);
        B=numel(ids); positive=phy.links.fraction(:,ids)>0;
        success=S>threshold;
        % Sparse link-to-UE reduction replaces a loop over every serving link.
        used=phy.links.toUE*double(positive);
        successPositive=success & reshape(positive,L,1,B);
        nSuccess=reshape(phy.links.toUE*reshape(double(successPositive),L,F*B),ue.n,F,B);
        allOK=nSuccess==reshape(used,ue.n,1,B);
        anyOK=nSuccess>0;
        weightedSuccess=success.*reshape(phy.links.fraction(:,ids),L,1,B);
        weighted=reshape(phy.links.toUE*reshape(weightedSuccess,L,F*B),ue.n,F,B);
        for b=1:B
            k=ids(b); in=observedRows & positive(:,b);
            for g=1:3
                rows=in & baseMasks(:,g);
                if any(rows)
                    sample=S(rows,:,b);
                    out.cdf(:,k,g)=empiricalCDF(10*log10(max(sample(:),realmin)),p.metrics.sinrGridDB);
                    x=success(rows,:,b); out.coverage(k,g)=mean(x(:));
                end
            end
            rows=find(in); sample=S(rows,:,b);
            switch lower(out.aggregateWeighting)
                case 'perue', w=1./used(phy.links.ue(rows),b);
                case 'perlink', w=ones(numel(rows),1);
                case 'fractions', w=phy.links.fraction(rows,k);
            end
            out.cdf(:,k,4)=empiricalCDF(10*log10(max(sample(:),realmin)),...
                p.metrics.sinrGridDB,repmat(w,F,1));
            a=allOK(observed,:,b); c=anyOK(observed,:,b); e=weighted(observed,:,b);
            out.coverage(k,4:6)=[mean(a(:)),mean(c(:)),mean(e(:))];
        end
    end
end
