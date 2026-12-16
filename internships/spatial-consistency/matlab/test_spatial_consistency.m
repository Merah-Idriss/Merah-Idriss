function test_spatial_consistency()
%TEST_SPATIAL_CONSISTENCY Deterministic field, array and propagation checks.
    oldState = rng;
    cleanup = onCleanup(@() rng(oldState));
    assert(abs(sc.path_loss(10, 1e9) - 53.4) < 1e-12);
    assert(abs(sc.spread([0; 2], [1; 1]) - 1) < 1e-12);
    assert(abs(sc.spread([179; -179]*pi/180, [1; 1], true) - pi/180) < 1e-12);
    array = sc.array_positions([2 3], 1);
    assert(norm(mean(array, 2)) < 1e-12 && abs(norm(array(:,1)-array(:,2))-.4) < 1e-12);
    z = sc.field([2 0 2; 3 0 3], [3 7], 128);
    assert(norm(z(:,1)-z(:,3)) < 1e-12);
    acf = spatial_correlation(false);
    assert(max(abs(acf.empirical-acf.target)) < .15);

    cfg = spatial_config();
    cfg.trackM = .25;
    cfg.rxShape = [2 3];
    cfg.txShape = [1 2];
    cfg.sinusoids = 64;
    cfg.clusterCount = 3;
    cfg.toneCount = 3;
    before = rng;
    a = run_spatial_consistency(cfg, false);
    assert(isequal(before, rng));
    b = run_spatial_consistency(cfg, false);
    assert(isequal(a.H, b.H));
    assert(isequal(size(a.H), [6 2 3 numel(a.timeS)]));
    assert(all(isfinite(a.H(:))) && norm(a.H(:)) > 0);
    assert(size(a.delayS,1) == 1 + 20*cfg.clusterCount);
    assert(all(all(a.delayS >= a.delayS(1,:) - 1e-16)));
    assert(max(abs(sum(a.power,1)-1)) < 1e-12);
    assert(abs(a.rmsDelayS(1)/a.largeScale.delayS(1) - 1) < 1e-8);
    assert(max(abs(a.delayS(1,:)*3e8 - vecnorm(a.rxM - cfg.txM))) < 1e-10);
    assert(max(abs(a.dopplerHz(:))) <= norm(cfg.velocityMps)*cfg.carrierHz/3e8 + 1e-6);
    assert(all(a.dopplerHz(1,:) > 0));
    assert(abs(norm(a.rxM(:,end) - cfg.rxM) - cfg.trackM) < 1e-10);

    cfg.velocityMps = -cfg.velocityMps;
    cfg.toneCount = 1;
    c = run_spatial_consistency(cfg, false);
    assert(all(c.dopplerHz(1,:) < 0));
    assert(norm(a.H(:,:,2,1)-c.H(:,:,1,1), 'fro') < 1e-12);
    grid = run_spatial_grid([cfg.rxM, cfg.rxM + [1;0;0], cfg.rxM], cfg);
    assert(max(abs(grid.similarity([1 3])-1)) < 1e-12);
    assert(grid.similarity(2) < 1);
    cfg.correlationM = .25 * ones(1,7);
    parts = run_segments(cfg);
    assert(numel(parts) == 2);
    assert(norm(parts{1}.rxM(:,end) - parts{2}.rxM(:,1)) < 1e-12);
    assert(abs(parts{1}.timeS(end) - parts{2}.timeS(1)) < 1e-12);
    assert(abs(parts{1}.largeScale.kLinear(end) - parts{2}.largeScale.kLinear(1)) < 1e-10);
    fprintf('Spatial field, array, delay, power and Doppler checks passed.\n');
end
