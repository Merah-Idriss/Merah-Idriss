function xy = sample_polygon_points(sampler,count)
% Pick a triangle in proportion to its area. Reflect the upper half square.
if numel(sampler.cdf)==1
    tri = ones(count,1);
else
    tri = 1 + sum(rand(count,1) > sampler.cdf(1:end-1).',2);
end
uv = rand(count,2);
flip = sum(uv,2)>1;
uv(flip,:) = 1-uv(flip,:);
xy = sampler.a + uv(:,1).*sampler.u(tri,:) + uv(:,2).*sampler.v(tri,:);
end
