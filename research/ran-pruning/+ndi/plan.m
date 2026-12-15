function [best,info] = plan(s,c)
% PLAN Screen candidates at peak demand and verify all periods.
[~,peak] = max(sum(s.demand,1));
n = size(s.sites,1);
best = true(n,1);
for t = 1:c.periods
    base(t) = ndi.solve(s,c,best,t); %#ok<AGROW>
end
assert(all([base.stable]),'The full deployment is unstable. Reduce peakDemand.');
a = base(peak);
% Protect isolated sites and cells with high load or weak service.
edge = accumarray(a.owner,double(a.pointRate<=a.edge),[n 1],@mean,0);
outage = accumarray(a.owner,1-a.pointCoverage,[n 1],@mean,0);
raw = [a.rho edge outage ndi.nearestNeighborDistance(s.sites)];
score = mean(raw./max(max(raw,[],1),eps),2);
candidates = [best ~logical(eye(n))];   % also test single removals
for fraction = c.retention
    p = ndi.retentionProbabilities(score,fraction,c.selectivity);
    candidates = [candidates rand(n,c.trials)<p]; %#ok<AGROW>
end
candidates = unique(candidates.','rows').';
order = [peak setdiff(1:c.periods,peak)];
bestMargin = -Inf;
for j = 1:size(candidates,2)
    mask = candidates(:,j);
    if ~any(mask) || nnz(mask)>nnz(best), continue; end
    margin = Inf;
    for t = order
        trial = ndi.solve(s,c,mask,t);
        thresholds = [c.coverageFraction*base(t).coverage, c.edgeFraction*base(t).edge];
        ratios = [trial.coverage trial.edge]./max(thresholds,realmin);
        ratios(thresholds==0) = Inf;
        margin = min([margin ratios]);
        if ~trial.stable, margin = -Inf; end
        if margin<1, break; end
    end
    if margin>=1 && (nnz(mask)<nnz(best) || margin>bestMargin)
        best = mask;
        bestMargin = margin;
    end
end
info = struct('score',score,'peakPeriod',peak,'margin',bestMargin,'baseline',base);
end
