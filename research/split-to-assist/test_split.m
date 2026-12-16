function test_split()
%TEST_SPLIT Exercise the component tests and the complete generated network.
    here = fileparts(mfilename('fullpath'));
    oldPath = path;
    oldRng = rng;
    restore = onCleanup(@() restoreSession(oldPath, oldRng)); %#ok<NASGU>
    addpath(fullfile(here,'simulator'), fullfile(here,'simulator','tests'));
    tests_core();
    tests_tight_file_rate();
    tests_markov_rates();
    tests_ap_placement();
    tests_channels();
    tests_channel_cache();

    example = split_demo(false);
    assert(max(abs(example.beta + example.fraction - 1)) < 1e-12);
    previous = rng;
    r = run_split_network();
    assert(isequal(previous, rng));
    t = r.density(1);
    assert(numel(r.cfg) == 18 && all(t.converged & t.feasible));
    lo = strcmp(r.rateNames,'tightLower');
    hi = strcmp(r.rateNames,'tightUpper');
    q = r.exactEdgeMbps;
    assert(all(isfinite(q(:))) && all(q(:,lo) <= q(:,hi) + 1e-7));
    ends = r.beta == 0 | r.beta == 1;
    assert(all(abs(q(ends,lo) - q(ends,hi)) < 1e-6));
    fprintf('PASS  Network sweep, convergence, rate bounds and endpoints.\n');
end

function restoreSession(previous, state)
    path(previous);
    rng(state);
end
