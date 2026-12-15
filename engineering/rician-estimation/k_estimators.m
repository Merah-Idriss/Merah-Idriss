function e = k_estimators(h,diffusePower)
% K_ESTIMATORS Columns are independent trials, rows are stirrer positions.
% K = |mu|^2 / E|h-mu|^2. The correction uses the complex-normal model.
n = size(h,1);
assert(n>2 && all(isfinite(h(:))) && isscalar(diffusePower) && diffusePower>0);
coherent = abs(mean(h,1)).^2;
spread = var(h,0,1);
assert(all(spread>0),'A perfectly deterministic channel has no finite K.');
e.known = coherent/diffusePower;
e.unknown = coherent./spread;
e.correctedKnown = e.known-1/n;
% The reciprocal sample variance contributes an extra (n-1)/(n-2).
% Keep negative estimates in linear units when measuring bias near K=0.
e.correctedUnknown = ((n-2)/(n-1))*e.unknown-1/n;
end
