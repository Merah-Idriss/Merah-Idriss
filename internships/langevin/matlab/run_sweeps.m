function out = run_sweeps(cfg, showPlot)
%RUN_SWEEPS Evaluate angular RMSE versus SNR and range mismatch.
%   Positive range errors put the source farther away than assumed.
%   The moving mean is a display statistic. Raw RMSE stays available.
    if nargin < 1
        cfg = localization_config();
    end
    if nargin < 2
        showPlot = (nargout == 0);
    end
    validateattributes(cfg.targetDeg, {'double'}, {'scalar','real','finite'});
    validateattributes(cfg.trials, {'double'}, {'integer','positive','scalar','finite'});
    validateattributes(cfg.snrGridDb, {'double'}, {'nonempty','vector','real','finite'});
    validateattributes(cfg.rangeErrorM, {'double'}, {'vector','nonempty','real','finite','>',-cfg.rangeM});
    previous = rng;
    cleanup = onCleanup(@() rng(previous)); %#ok<NASGU>
    rng(cfg.seed, 'twister');
    out.config = cfg;
    out.snrGridDb = cfg.snrGridDb(:).';
    out.rangeErrorM = cfg.rangeErrorM(:).';
    out.snrRmseDeg = zeros(size(out.snrGridDb));
    out.rangeRmseDeg = zeros(size(out.rangeErrorM));

    dict = doa.dictionary(cfg, cfg.sweepRangeM);
    signal = doa.select_angles(dict, cfg.targetDeg);
    for k = 1:numel(out.snrGridDb)
        out.snrRmseDeg(k) = rmse_deg(dict, signal, out.snrGridDb(k), cfg);
    end
    out.snrMovingMeanDeg = zeros(size(out.snrGridDb));
    for k = 1:numel(out.snrGridDb)
        half = min([2, k-1, numel(out.snrGridDb)-k]);
        out.snrMovingMeanDeg(k) = mean(out.snrRmseDeg(k-half:k+half));
    end

    dict = doa.dictionary(cfg, cfg.rangeM);
    reference = doa.select_angles(dict, cfg.targetDeg);
    for k = 1:numel(out.rangeErrorM)
        % A constant path-amplitude factor cancels in the normalised score.
        actual = reference .* exp(-1i*dict.waveNumber*out.rangeErrorM(k));
        out.rangeRmseDeg(k) = rmse_deg(dict, actual, cfg.snrDb, cfg);
    end
    if showPlot
        figure('Name', 'Sensitivity of the direction estimate');
        subplot(2,1,1);
        plot(out.snrGridDb, out.snrRmseDeg, 'o-', ...
             out.snrGridDb, out.snrMovingMeanDeg, '--', 'LineWidth', 1.4);
        xlabel('SNR (dB)');
        ylabel('Angular RMSE (degrees)');
        legend('Monte Carlo', 'Moving mean');
        grid on;
        subplot(2,1,2);
        plot(out.rangeErrorM, out.rangeRmseDeg, 'o-', 'LineWidth', 1.4);
        xlabel('Actual minus assumed range (m)');
        ylabel('Angular RMSE (degrees)');
        grid on;
    end
end

function value = rmse_deg(dict, signal, snrDb, cfg)
    x = doa.observe(signal, snrDb, cfg.trials);
    estimated = doa.match(dict, x);
    value = sqrt(mean((estimated - cfg.targetDeg).^2));
end
