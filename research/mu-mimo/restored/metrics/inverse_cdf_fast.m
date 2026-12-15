function xq = inverse_cdf_fast(x,F,q)
%INVERSE_CDF_FAST Read a quantile from a monotone CDF on the rate grid.
if isempty(x) || isempty(F), xq = NaN; return; end
q = min(max(q,0),1);
idx = find(F>=q,1,'first');
if isempty(idx), idx = numel(x); end
xq = x(idx);
end
