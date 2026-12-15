function F = empirical_cdf_on_grid_fast(samples,xgrid)
% Use the shared bin edges for every BS and realization.
samples = max(samples(isfinite(samples)),0);
if isempty(samples), F = []; return; end
edges = [-Inf; xgrid(:)];
counts = histcounts(samples(:),edges);
F = enforce_cdf(cumsum(counts(:))/numel(samples));
end
