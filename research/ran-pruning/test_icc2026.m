function test_icc2026()
%TEST_ICC2026 Verify retention, feasibility, reassociation and tie-breaking.
    previous = rng;
    r = run_icc2026(80,34);
    assert(isequal(previous,rng));
    assert(r.evaluated > 0 && r.evaluated <= r.draws);
    assert(abs(sum(r.retention)-r.expectedSites) < 1e-10);
    [~,order] = sort(r.baseline.rho);
    assert(all(diff(r.retention(order)) >= -1e-12));
    assert(nnz(r.edgePriority.active) == nnz(r.coveragePriority.active));
    assert(r.edgePriority.edge >= r.coveragePriority.edge);
    assert(r.coveragePriority.coverage >= r.edgePriority.coverage);
    total = sum(r.baseline.demandBySite);
    for key = {'edgePriority','coveragePriority','greedy'}
        a = r.(key{1});
        assert(a.stable && a.coverage >= r.limits(1) && a.edge >= r.limits(2));
        assert(all(a.active(a.owner)) && all(a.rho(~a.active) == 0));
        assert(abs(sum(a.demandBySite)/total-1) < 1e-12);
    end
    fprintf('PASS  ICC retention law, service constraints and association.\n');
end
