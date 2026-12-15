function a = solve(s,c,active,t)
% SOLVE Reassociate every demand point, then solve the load coupling.
% Inactive sites neither serve users nor contribute interference.
active = active(:);
assert(islogical(active) && any(active) && numel(active)==size(s.sites,1));
d = s.d2;
d(:,~active) = Inf;
[~,owner] = min(d,[],2);
n = numel(owner);
ix = sub2ind(size(d),(1:n)',owner);
modes = sqrt(s.gain(ix)).*s.singular;
if strcmp(c.power,'waterfill')
    for k = 1:c.draws
        q = ndi.allocateSvdPower(modes(:,:,k),c.noise,c.transmit);
        modes(:,:,k) = modes(:,:,k).*sqrt(q);
    end
else
    modes = modes.*sqrt(c.transmit/c.layers);
end
signal = modes.^2;
cross = c.transmit*s.gain;
cross(ix) = 0;                       % exclude the entire serving link
rho = zeros(size(active));
for k = 1:c.iterations
    % Uncorrelated interfering arrays give scalar mean interference
    % after unit-norm receive combining. Average rates over fading first.
    gamma = signal./(c.noise+cross*rho);
    rate = c.bandwidth*mean(sum(log2(1+gamma),2),3);
    offered = ndi.offeredLoad(rate,s.demand(:,t),owner,numel(rho));
    residual = min(offered,1)-rho;
    if norm(residual,Inf)<=c.tolerance, break; end
    if k==c.iterations, error('ndi:convergence','Load fixed point did not converge.'); end
    rho = rho+c.relaxation*residual;
end
% A saturated load can be a fixed point. Preserve the uncapped demand.
a.owner = owner;
a.active = active;
a.offered = offered;
a.rho = rho;
a.iterations = k;
a.stable = all(offered<1);
a.pointRate = rate.*max(1-offered(owner),0);
a.pointCoverage = mean(max(gamma,[],2)>=c.threshold,3);
a.coverage = mean(a.pointCoverage);
rates = sort(a.pointRate);
a.edge = rates(ceil(.05*n));           % inverse spatial CDF, equal-area grid
a.demandBySite = accumarray(owner,s.demand(:,t),size(active));
end
