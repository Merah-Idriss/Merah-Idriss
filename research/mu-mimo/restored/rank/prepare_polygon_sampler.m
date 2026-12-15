function sampler = prepare_polygon_sampler(xy)
% A clipped Voronoi cell in the square is convex. Fan triangulation allows
% exact area sampling without rejecting points or relying on a toolbox.
if size(xy,1)<3 || any(~isfinite(xy(:)))
    error('Expected a finite polygon with at least three vertices.');
end
a = xy(1,:);
u = xy(2:end-1,:)-a;
v = xy(3:end,:)-a;
twiceArea = abs(u(:,1).*v(:,2) - u(:,2).*v(:,1));
keep = twiceArea>0;
assert(any(keep),'Cannot calibrate a zero-area cell.');
sampler.a = a;
sampler.u = u(keep,:);
sampler.v = v(keep,:);
sampler.cdf = cumsum(twiceArea(keep))/sum(twiceArea(keep));
sampler.cdf(end) = 1;
end
