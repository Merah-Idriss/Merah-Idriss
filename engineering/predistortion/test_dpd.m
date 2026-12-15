function test_dpd()
%TEST_DPD Check the model, update law, NMSE convention and both experiments.
    cfg = p(7, 3, 200, 0.99);
    assert(cfg.number_basis_function == 21);
    assert(isequal(cfg.coeff, [1; zeros(20,1)]));
    u = [1i; -2; 3+4i; 1-1i];
    assert(isequal(predistort(u.', cfg), u));
    B = basis_function(cfg, u);
    assert(isequal(B(:,2), [0; u(1:end-1)]));
    assert(isequal(B(:,3), [0; 0; u(1:end-2)]));
    assert(isequal(B(:,4), u .* abs(u)));
    assert(isequal(pa(u, [1; 0; 2]), u + 2 * u.^3));

    % Analytic least-squares solution for a single complex linear tap.
    gain = 2 + 1i;
    cfg = p(1,1,1,0.7);
    y = gain * u;
    target = 0.3 + 0.7 * ((y' * u) / (y' * y + 0.001));
    [model, history] = ILA(u, gain, cfg);
    assert(abs(model.coeff - target) < 1e-12);
    assert(abs(learning(cfg, gain, u) - target) < 1e-12);
    assert(isequal(history.iteration, [0;1]));
    assert(history.outputNMSEdB(end) < history.outputNMSEdB(1));

    % RMS matching removes a positive gain but preserves phase.
    data = struct('Meas', u, 'Est', 2i * u);
    stats = nmse(data);
    assert(stats.Mag < -250);
    assert(abs(stats.Z - 10*log10(2)) < 1e-10);
    stats = nmse(data, struct('Normalize','off'));
    assert(abs(stats.Z - 10*log10(5)) < 1e-10);

    % Values independently checked with an augmented least-squares solver.
    names = {'script','slides'};
    expected = [200, -19.05486, -64.87231; 20, -17.22628, -51.73554];
    for k = 1:numel(names)
        r = run_dpd(names{k}, false);
        assert(numel(r.history.iteration) == expected(k,1) + 1);
        assert(abs(r.outputNMSE.Z - expected(k,2)) < 0.02);
        assert(abs(r.feedbackNMSE.Mag - expected(k,3)) < 0.02);
        assert(abs(r.history.outputNMSEdB(end) - r.outputNMSE.Z) < 1e-9);
        assert(abs(r.history.outputNMSEdB(1) - r.baselineNMSE.Z) < 1e-9);
        assert(isequal(r.output, pa(predistort(r.reference,r.model),r.pa_coeff)));
    end
    fprintf('\nAll DPD checks passed.\n');
end
