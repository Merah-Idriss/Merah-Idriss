function F = empirical_cdf_on_grid_fast(samples,xgrid)
% EMPIRICAL_CDF_ON_GRID_FAST Right-continuous empirical CDF, including ties.
% Sort both lists together. Mark observations before grid points of the
% same value so the cumulative count at x includes all samples equal to x.
samples = max(samples(isfinite(samples)),0);
if isempty(samples), F = []; return; end
n = numel(samples);
[~,order] = sort([samples(:);xgrid(:)]);
count = cumsum(order<=n);
F = zeros(numel(xgrid),1);
onGrid = order>n;
F(order(onGrid)-n) = count(onGrid)/n;
end
