function targets = ComputeTargets(manifest,p,cfg)
%COMPUTETARGETS Average realization CDFs FIRST; then invert for fifth percentile.
% Large job summaries are streamed from disk. Infeasible jobs are not dropped.
D=max([manifest.density]); K=numel(cfg);
G=numel(p.metrics.rateGridMbps); Gs=numel(p.metrics.sinrGridDB);
assert(~isempty(manifest),'BSAP:EmptyManifest','No equilibrium results supplied.');
first=load(manifest(1).resultFile,'summary');
if isfield(first.summary,'rateNames'), rateNames=first.summary.rateNames;
else, rateNames={'harmonicLower','sumUpper','tightUpper','weightedDiagnostic'}; end
M=numel(rateNames); clear first
targets=struct('cfg',cfg,'params',p,'rateNames',{rateNames},'density',struct([]));
for d=1:D
    ids=find([manifest.density]==d);
    t=struct('rateCDF',zeros(G,K,M),'rateCount',zeros(G,K,M),...
        'sinrCDF',zeros(Gs,K,4),'sinrCount',zeros(Gs,K,4),...
        'coverage',zeros(K,6),'coverageCount',zeros(K,6),...
        'feasible',true(1,K),'converged',true(1,K),'nJobs',numel(ids),...
        'nNonempty',0,'maxIterations',zeros(1,K),'cdfMassAtLastGrid',[],...
        'maxActivityResidual',zeros(1,K),'maxJointResidual',zeros(1,K),...
        'cellEdgeMbps',nan(K,M),'quantileBracketMbps',nan(K,M,2),...
        'bestOmegaLower',nan(numel(p.precoders),numel(p.activities)),...
        'bestOmegaTightLower',nan(numel(p.precoders),numel(p.activities)));
    for j=ids
        loaded=load(manifest(j).resultFile,'summary'); s=loaded.summary;
        if ~isfield(s,'rateNames'), s.rateNames={'harmonicLower','sumUpper','tightUpper','weightedDiagnostic'}; end
        assert(isequal(s.rateNames,rateNames),'BSAP:RateMetricMismatch',...
            'Result summaries contain different rate metrics. Rerun all jobs with one code version.');
        assert(isequaln(s.cfg,cfg),'Configuration mismatch in result cache.');
        bsapAssertActivitySettings(s.params,p,cfg);
        assert(isequal(s.params.metrics.sinrGridDB,p.metrics.sinrGridDB) && ...
            isequal(s.params.metrics.rateGridMbps,p.metrics.rateGridMbps),...
            'Metric grids changed: run equilibria again.');
        t.feasible=t.feasible&s.feasible; t.converged=t.converged&s.converged;
        t.maxIterations=max(t.maxIterations,s.maxIterations);
        if isfield(s,'maxActivityResidual')
            t.maxActivityResidual=max(t.maxActivityResidual,s.maxActivityResidual);
        end
        if isfield(s,'maxJointResidual')
            t.maxJointResidual=max(t.maxJointResidual,s.maxJointResidual);
        end
        if s.nObserved>0, t.nNonempty=t.nNonempty+1; end
        x=s.rateCDF; valid=isfinite(x); x(~valid)=0;
        t.rateCDF=t.rateCDF+x; t.rateCount=t.rateCount+valid;
        if size(s.sinrCDF,3)~=4 || ~isfield(s,'sinrAggregateWeighting')
            error('BSAP:OldSINRSummary', ...
                'Saved summaries lack aggregate SINR. Rerun Section 3 with the updated code.');
        end
        expected='perUE';
        if isfield(p.metrics,'aggregateSINRWeighting'), expected=p.metrics.aggregateSINRWeighting; end
        if ~strcmpi(s.sinrAggregateWeighting,expected)
            error('BSAP:SINRWeightingChanged', ...
                'Aggregate SINR weighting changed. Rerun Section 3.');
        end
        t.sinrAggregateWeighting=s.sinrAggregateWeighting;
        x=s.sinrCDF; valid=isfinite(x); x(~valid)=0;
        t.sinrCDF=t.sinrCDF+x; t.sinrCount=t.sinrCount+valid;
        x=s.coverage; valid=isfinite(x); x(~valid)=0;
        t.coverage=t.coverage+x; t.coverageCount=t.coverageCount+valid;
        t.coverageNames=s.coverageNames; t.sinrLinkNames=s.sinrLinkNames;
    end
    t.rateCDF=t.rateCDF./t.rateCount;
    t.sinrCDF=t.sinrCDF./t.sinrCount;
    t.coverage=t.coverage./t.coverageCount;
    t.cdfMassAtLastGrid=squeeze(t.rateCDF(end,:,:));
    for k=1:K
        for m=1:M
            [q,bracket]=quantileFromCDF(p.metrics.rateGridMbps,t.rateCDF(:,k,m),p.metrics.delta);
            t.cellEdgeMbps(k,m)=q;
            t.quantileBracketMbps(k,m,:)=reshape(bracket,1,1,2);
        end
    end
    for ip=1:numel(p.precoders)
        for ia=1:numel(p.activities)
            kk=find([cfg.precoderIndex]==ip & [cfg.activityIndex]==ia & t.feasible);
            if isempty(kk), continue; end
            score=t.cellEdgeMbps(kk,1); use=isfinite(score); kk=kk(use); score=score(use);
            if isempty(kk), continue; end
            [~,j]=max(score); t.bestOmegaLower(ip,ia)=cfg(kk(j)).omega;
            tight=find(strcmp(rateNames,'tightLower'),1);
            if ~isempty(tight)
                ids=find([cfg.precoderIndex]==ip & [cfg.activityIndex]==ia & t.feasible);
                score=t.cellEdgeMbps(ids,tight); ids=ids(isfinite(score)); score=score(isfinite(score));
                if ~isempty(ids)
                    [~,j]=max(score); t.bestOmegaTightLower(ip,ia)=cfg(ids(j)).omega;
                end
            end
        end
    end
    if d==1
        targets.density=repmat(t,1,D);
    else
        targets.density(d)=t;
    end
end
end
