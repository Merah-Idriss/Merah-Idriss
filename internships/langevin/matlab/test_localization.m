function test_localization()
%TEST_LOCALIZATION Exercise both exports, pilot fitting and range error.
    previous = rng;
    cleanup = onCleanup(@() rng(previous)); %#ok<NASGU>
    rng(77, 'twister');
    for source = {'matlab','cst'}
        cfg = localization_config(source{1});
        d = doa.dictionary(cfg, cfg.rangeM);
        assert(isequal(size(d.signatures), [220 37]));
        assert(isequal(d.thetaDeg, 0:5:180));
        assert(max(abs(sum(abs(d.signatures).^2, 1)-1)) < 1e-12);
        assert(d.frequencyHz(end) == 6e9);
        if strcmp(source{1}, 'matlab')
            assert(d.frequencyHz(1) == 4e9);
        else
            assert(d.frequencyHz(1) == 4.6e9);
        end
        cfg.snrDb = Inf;
        before = rng;
        demo = run_localization(cfg, false);
        assert(isequal(rng, before));
        assert(demo.singleDeg == cfg.singleDeg);
        assert(isequal(demo.multipleDeg, cfg.multipleDeg));
        assert(max(abs(max(demo.multipleScore, [], 1)-1)) < 1e-12);
        % A complex pilot tests both phase preservation and row ordering.
        pilots = randn(3,8) + 1i*randn(3,8);
        response = doa.select_angles(d, cfg.multipleDeg) .* cfg.multipleGain;
        fitted = doa.match(d, response*pilots, pilots);
        assert(isequal(fitted, cfg.multipleDeg));
        assert(isequal(doa.match(d, d.signatures*(.2+.8i)), d.thetaDeg));
        other = cfg;
        other.component = 'x';
        other.azimuthDeg = 210;
        alternate = doa.dictionary(other, cfg.rangeM);
        assert(norm(alternate.signatures - d.signatures, 'fro') > .1);

        cfg.trials = 25;
        cfg.rangeErrorM = [-10 0 10];
        sweep = run_sweeps(cfg,false);
        assert(sweep.rangeRmseDeg(2) == 0);
        assert(abs(sweep.snrMovingMeanDeg(4)-mean(sweep.snrRmseDeg(2:6))) < 1e-10);
        assert(isequal(sweep, run_sweeps(cfg,false)));
        assert(all(sweep.snrRmseDeg >= 0 & sweep.snrRmseDeg <= 180));
        expect_error(@() doa.match(d, ones(220,4), ones(2,4)), 'doa:Pilots');
        expect_error(@() doa.match(d, zeros(220,1)), 'doa:Signature');
        expect_error(@() doa.select_angles(d, 52), 'doa:OffGrid');
    end
    fprintf('Field axes, angle search, independent pilots and Monte Carlo checks passed.\n');
end

function expect_error(call, expected)
    try
        call();
    catch issue
        assert(strcmp(issue.identifier, expected));
        return
    end
    error('doa:Test', 'Expected rejection with identifier %s.', expected);
end
