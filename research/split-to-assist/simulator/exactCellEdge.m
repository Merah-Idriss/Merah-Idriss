function exact = exactCellEdge(manifest,p,cfg)
%EXACTCELLEDGE Exact generalized inverse of the empirical CDF MIXTURE.
% Configuration batches bound RAM and reuse each disk read across metrics.
% Each nonempty UE-location realization and shadow draw has equal weight,
% and each UE inside it has weight1/N_obs. No realization quantiles averaged.
D=max([manifest.density]); K=numel(cfg);
assert(~isempty(manifest),'BSAP:EmptyManifest','No equilibrium results supplied.');
first=load(manifest(1).resultFile,'summary');
if isfield(first.summary,'rateNames'), rateNames=first.summary.rateNames;
else, rateNames={'harmonicLower','sumUpper','tightUpper','weightedDiagnostic'}; end
M=numel(rateNames); clear first
exact=nan(K,M,D);
for d=1:D
    jobs=find([manifest.density]==d);
    for first=1:p.compute.scenarioBatchSize:K
        kk=first:min(K,first+p.compute.scenarioBatchSize-1);
        values=cell(numel(jobs),numel(kk),M); weights=cell(numel(jobs),1);
        for jj=1:numel(jobs)
            x=load(manifest(jobs(jj)).resultFile,'summary'); s=x.summary;
            if ~isfield(s,'rateNames'), s.rateNames={'harmonicLower','sumUpper','tightUpper','weightedDiagnostic'}; end
        assert(isequal(s.rateNames,rateNames),'BSAP:RateMetricMismatch',...
                'Result summaries contain different rate metrics. Rerun all jobs with one code version.');
            assert(isequaln(s.cfg,cfg),'Configuration mismatch in result cache.');
            bsapAssertActivitySettings(s.params,p,cfg);
            assert(~isempty(s.rawRate) || s.nObserved==0,...
                'Enable metrics.storeRawRates and run equilibrium block again.');
            if s.nObserved==0, continue; end
            S=size(s.rawRate,4);
            weights{jj}=ones(s.nObserved*S,1)/(s.nObserved*S);
            for column=1:numel(kk)
                for m=1:M
                    values{jj,column,m}=double(reshape(s.rawRate(:,kk(column),m,:),[],1));
                end
            end
        end
        w=vertcat(weights{:});
        if isempty(w), continue; end
        w=w/sum(w);
        % Roundoff at an exact probability jump (e.g.2/40=.05) must not
        % advance to the next sample. Tolerance is far below one sample mass.
        tol=min(64*eps*numel(w),0.001*min(w));
        for column=1:numel(kk)
            for m=1:M
                v=vertcat(values{:,column,m}); [v,order]=sort(v);
                c=cumsum(w(order));
                j=find(c>=p.metrics.delta-tol,1,'first');
                exact(kk(column),m,d)=v(j)/1e6;
            end
        end
    end
end
end
