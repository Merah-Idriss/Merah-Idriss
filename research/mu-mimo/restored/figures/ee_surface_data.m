function D = ee_surface_data(epsilon_vec,M_label,EE)
% EE_SURFACE_DATA Compute extrema from observed samples before interpolation.
x = epsilon_vec(:).';
y = (1:numel(M_label)).';
if ~isequal(size(EE),[numel(y) numel(x)]) || isempty(EE)
    error('EE must have one row per antenna configuration and one column per epsilon.');
end
if any(~isfinite(x)) || any(diff(x)<=0)
    error('Provide strictly increasing finite epsilon values.');
end
D.epsilon_vec = x;
D.M_label = M_label(:);
D.EE_mat = EE;
[D.bestEE,D.bestMidx,D.bestEpsIdx] = findBestFinite(EE);
D.bestEpsilon = NaN;
if isfinite(D.bestEE), D.bestEpsilon = x(D.bestEpsIdx); end
D.epsilonStar = nan(size(y));
D.EEStar = nan(size(y));
for j = 1:numel(y)
    [D.EEStar(j),~,k] = findBestFinite(EE(j,:));
    if isfinite(k), D.epsilonStar(j) = x(k); end
end
% Add display samples inside each interval. Preserve holes and every original point.
D.xFine = subdivide(x,10);
D.yFine = subdivide(y.',7);
A = smooth_rows(x,EE,D.xFine);
D.Z = smooth_rows(y.',A.',D.yFine).';
end

function fine = subdivide(x,n)
if numel(x)==1, fine=x; return; end
span = (0:n-1)'/n;
segments = x(1:end-1) + span.*diff(x);
fine = [segments(:).' x(end)];
end

function Z = smooth_rows(x,A,xx)
Z = nan(size(A,1),numel(xx));
for i = 1:size(A,1)
    cuts = diff([false isfinite(A(i,:)) false]);
    first = find(cuts==1);
    last = find(cuts==-1);
    for j = 1:numel(first)
        ii = first(j):last(j)-1;
        take = xx>=x(ii(1)) & xx<=x(ii(end));
        if numel(ii)==1
            Z(i,take) = A(i,ii);
        else
            Z(i,take) = interp1(x(ii),A(i,ii),xx(take),'pchip');
        end
    end
end
end
