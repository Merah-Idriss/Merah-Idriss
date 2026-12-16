function [q,bracket] = quantileFromCDF(grid,F,delta)
%QUANTILEFROMCDF Generalized inverse on evaluation grid (no interpolation).
% bracket reports quantization uncertainty; upper endpoint is reported.
grid=grid(:); F=F(:);
assert(numel(grid)==numel(F),'CDF grid dimension mismatch.');
if all(isnan(F)), q=NaN; bracket=[NaN NaN]; return; end
i=find(F>=delta,1,'first');
if isempty(i), q=NaN; bracket=[grid(end) Inf]; return; end
q=grid(i);
if i==1, low=grid(1); else, low=grid(i-1); end
bracket=[low q];
end
