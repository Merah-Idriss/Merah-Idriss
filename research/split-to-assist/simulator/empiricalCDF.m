function F = empiricalCDF(values,grid,weights)
%EMPIRICALCDF Right-continuous (optionally weighted) empirical CDF.
% F(x)=sum_i weights(i)*1{values(i)<=x}/sum_i weights(i).  Weights may
% contain zeros, but must be finite and nonnegative. Sorting/unique counts
% avoid allocating a samples-by-grid comparison tensor. No toolbox needed.
values=values(:); grid=grid(:);
assert(all(isfinite(values)),'Nonfinite CDF samples.');
if nargin<3 || isempty(weights), weights=ones(size(values)); end
weights=double(weights(:));
assert(numel(weights)==numel(values),'CDF sample/weight counts differ.');
assert(all(isfinite(weights)&weights>=0),'Invalid CDF weights.');
keep=weights>0; values=values(keep); weights=weights(keep);
if isempty(values), F=nan(size(grid)); return; end
[v,~,j]=unique(values);
counts=accumarray(j,weights);
c=cumsum(counts)/sum(counts);
if numel(v)==1
    F=double(grid>=v);
else
    F=interp1(v,c,grid,'previous',0);
    F(grid>=v(end))=1;
end
F=max(0,min(1,F));
end
