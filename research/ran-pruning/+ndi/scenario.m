function s = scenario(c)
% SCENARIO Generate sites, a fixed quadrature grid and a moving hotspot.
% A local coordinate system is used throughout. No input files are read.
assert(c.layers >= 1 && c.layers <= min(c.rx,c.tx));
assert(ismember(c.power,{'equal','waterfill'}));
assert(c.periods>=2 && c.grid>=4 && c.draws>=1 && c.peakDemand>0);
[x,y] = meshgrid((1:2:5)/6);
s.sites = c.side*([x(:),y(:)] + .09*(rand(9,2)-.5));
[x,y] = meshgrid(((1:c.grid)-.5)/c.grid);
s.xy = c.side*[x(:),y(:)];
s.d2 = (s.xy(:,1)-s.sites(:,1)').^2 + (s.xy(:,2)-s.sites(:,2)').^2;
s.gain = 1e-4*(s.d2+20^2).^(-1.65);
s.demand = zeros(numel(x),c.periods);
for t = 1:c.periods
    u = (t-1)/(c.periods-1);
    density = .25+exp(-((x(:)-.2-.6*u).^2+(y(:)-.6).^2)/.04);
    s.demand(:,t) = c.peakDemand*(.25+.75*sin(pi*u)^2)*density/sum(density);
end
% Unit-variance complex entries. The normalization is in expectation.
% Reuse the same draws across masks and fixed-point steps.
s.singular = zeros(numel(x),c.layers,c.draws);
for n = 1:numel(x)
    for k = 1:c.draws
        H = (randn(c.rx,c.tx)+1i*randn(c.rx,c.tx))/sqrt(2);
        sv = svd(H);
        s.singular(n,:,k) = sv(1:c.layers).';
    end
end
end
