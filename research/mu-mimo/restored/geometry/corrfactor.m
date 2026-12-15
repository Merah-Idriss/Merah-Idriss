function [cf,areasSp,areasS,matchIdx] = corrfactor(Vexp,Vinner,varargin)
% Match cell nuclei and return padded area divided by clipped area.
parser = inputParser;
addParameter(parser,'Tol',1e-9);
addParameter(parser,'WarnOnMissing',true);
parse(parser,varargin{:});
N = size(Vinner.XY,1);
cf = nan(N,1); areasSp = cf; areasS = cf; matchIdx = cf;
for b = 1:N
    areasS(b) = cell_area(Vinner,b);
    distance = sqrt(sum((Vexp.XY - Vinner.XY(b,:)).^2,2));
    [d,j] = min(distance);
    if isempty(j) || d > parser.Results.Tol
        if parser.Results.WarnOnMissing
            warning('MUMIMO:NoMatch','No matching padded site for inner BS %d.',b);
        end
        continue;
    end
    matchIdx(b) = j;
    areasSp(b) = cell_area(Vexp,j);
    if areasS(b)>0 && isfinite(areasSp(b)), cf(b) = areasSp(b)/areasS(b); end
end
end

function a = cell_area(V,b)
a = NaN;
if b > numel(V.C), return; end
idx = V.C{b};
if numel(idx)<3 || any(~isfinite(idx)), return; end
xy = V.V(idx,:);
if any(~isfinite(xy(:))), return; end
a = polyarea(xy(:,1),xy(:,2));
end
