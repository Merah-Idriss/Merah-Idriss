function manifest = runEquilibria(deployments,jobs,p,cfg)
%RUNEQUILIBRIA One parallel UE-job level; shadow realizations reuse each base.
manifest=jobs;
if canUseParallel(p.compute.parallel)
    parfor j=1:numel(jobs)
        runOne(deployments{jobs(j).density,jobs(j).bs},jobs(j),p,cfg);
    end
else
    for j=1:numel(jobs)
        runOne(deployments{jobs(j).density,jobs(j).bs},jobs(j),p,cfg);
    end
end
end

function runOne(net,job,p,cfg)
cached=load(job.cacheFile,'base','signature');
assert(isequaln(cached.signature,channelCacheSignature(net,job.ue,p)),...
    'Channel cache is stale. Run the channel-generation block again.');
base=cached.base; clear cached
ue=job.ue; K=numel(cfg); S=p.nRealShadow;
metricNames={'harmonicLower','sumUpper','tightUpper','weightedDiagnostic','tightLower'};
M=numel(metricNames);
G=numel(p.metrics.rateGridMbps); Gs=numel(p.metrics.sinrGridDB);
summary=struct('cfg',cfg,'params',p,'density',job.density,'bs',job.bs,...
    'ueRealization',job.ueRealization,'nObserved',sum(ue.observe),...
    'nPopulation',sum(ue.isPopulation),'nQuadrature',ue.n,...
    'rateNames',{metricNames},'rateCDF',zeros(G,K,M),...
    'sinrCDF',zeros(Gs,K,4),'sinrCount',zeros(Gs,K,4),...
    'coverage',zeros(K,6),'coverageCount',zeros(K,6),...
    'feasible',true(1,K),'converged',true(1,K),...
    'maxIterations',zeros(1,K),'meanTheta',zeros(numel(net.isBS),K),...
    'maxRawResidual',zeros(1,K),'maxActivityResidual',zeros(1,K),...
    'maxJointResidual',zeros(1,K),'shadowMethod','','rawRate',[]);
if p.metrics.storeRawRates
    summary.rawRate=zeros(summary.nObserved,K,M,S,'single');
end
for s=1:S
    if p.compute.verbose
        fprintf('FP density%d BS%d UE%d shadow%d/%d (%d configurations)\n',...
            job.density,job.bs,job.ueRealization,s,S,K);
    end
    ch=shadowingRealization(net,ue,base,p,s);
    sol=FixedPointIterations(net,ue,ch,p,cfg);
    summary.shadowMethod=ch.shadowMethod;
    summary.feasible=summary.feasible&sol.feasible;
    summary.converged=summary.converged&sol.converged;
    summary.maxIterations=max(summary.maxIterations,sol.iterations);
    summary.meanTheta=summary.meanTheta+sol.theta/S;
    summary.maxRawResidual=max(summary.maxRawResidual,sol.rawResidual);
    if isfield(sol,'activityResidual')
        summary.maxActivityResidual=max(summary.maxActivityResidual,sol.activityResidual);
    end
    if isfield(sol,'jointResidual')
        summary.maxJointResidual=max(summary.maxJointResidual,sol.jointResidual);
    else
        summary.maxJointResidual=max(summary.maxJointResidual,sol.rawResidual);
    end
    for m=1:M
        values=sol.rates.(metricNames{m})(ue.observe,:);
        if summary.nObserved>0
            for k=1:K
                summary.rateCDF(:,k,m)=summary.rateCDF(:,k,m)+...
                    empiricalCDF(values(:,k)/1e6,p.metrics.rateGridMbps)/S;
            end
        end
        if p.metrics.storeRawRates, summary.rawRate(:,:,m,s)=single(values); end
    end
    x=sol.sinrSummary.cdf; valid=isfinite(x); x(~valid)=0;
    summary.sinrCDF=summary.sinrCDF+x; summary.sinrCount=summary.sinrCount+valid;
    x=sol.sinrSummary.coverage; valid=isfinite(x); x(~valid)=0;
    summary.coverage=summary.coverage+x; summary.coverageCount=summary.coverageCount+valid;
end
summary.sinrCDF=summary.sinrCDF./summary.sinrCount;
summary.coverage=summary.coverage./summary.coverageCount;
if summary.nObserved==0, summary.rateCDF(:)=NaN; end
summary.sinrLinkNames=sol.sinrSummary.linkNames;
summary.sinrAggregateWeighting=sol.sinrSummary.aggregateWeighting;
summary.coverageNames=sol.sinrSummary.coverageNames;
summary.areaCorrection=net.correction;
summary.lambdaAP=net.lambdaAP;
summary.maxMeanEdgeCount=net.meanAPPerEdge;
if isfield(sol,'requestRate')
    % Geometry/fraction-dependent quantities are identical across shadows.
    summary.requestRate=sol.requestRate;
    summary.partnerRequestRatio=sol.partnerRequestRatio;
    summary.activityLinkTx=sol.links.tx;
    summary.activityLinkPartner=sol.links.partner;
    summary.activityLinkUE=sol.links.ue;
end
save(job.resultFile,'summary','-v7');
end
