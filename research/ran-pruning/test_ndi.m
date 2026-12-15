function test_ndi()
% TEST_NDI Independent checks for demand, stability, power and selection.
c = ndi_config();
c.grid = 10;
c.draws = 3;
c.periods = 3;
c.trials = 2;
r = run_ndi(c);
s = r.scenario;
p = ndi.retentionProbabilities((0:8)',.47,6);
assert(abs(mean(p)-.47)<1e-12 && all(diff(p)>0));
q = ndi.allocateSvdPower([1 1; 3 0],1,2);
assert(norm(q-[1 1;2 0])<1e-12);
for t = 1:c.periods
    b = r.baseline.period(t);
    a = r.pruned.period(t);
    assert(a.stable && a.coverage>=b.coverage*c.coverageFraction);
    assert(a.edge>=b.edge*c.edgeFraction);
    for f = {'baseline','sleep','pruned','combined'}
        o = r.(f{1});
        u = o.period(t);
        assert(abs(sum(u.demandBySite)/sum(s.demand(:,t))-1)<1e-12);
        assert(all(u.active(u.owner)) && all(u.rho(~u.active)==0));
        assert(all(~u.active | o.installed));
        if t>1, assert(o.wakes(t)==nnz(o.active(:,t) & ~o.active(:,t-1))); end
    end
end
% Verify a one-site flat channel in closed form, including overload.
s.gain(:) = 1;
s.singular(:) = 1;
c.power = 'waterfill';
c.transmit = 2;
c.noise = 1;
only = false(9,1);
only(1) = true;
s.demand(:,1) = c.bandwidth/size(s.demand,1);
a = ndi.solve(s,c,only,1);
assert(abs(a.offered(1)-.5)<1e-12 && abs(a.edge/c.bandwidth-1)<1e-12);
s.demand(:,1) = 3*s.demand(:,1);
a = ndi.solve(s,c,only,1);
assert(~a.stable && a.edge==0 && a.offered(1)>1);
fprintf('PASS  NDI load, reassociation, quantiles, retention, sleep and SVD power\n');
end
