function out = run_localization(cfg, showPlot)
%RUN_LOCALIZATION Locate one source, then separate simultaneous pilot signals.
%   OUT = RUN_LOCALIZATION() runs both examples on the original MAT cuts.
%   OUT = RUN_LOCALIZATION(LOCALIZATION_CONFIG('cst'), false) changes data.
    if nargin < 1
        cfg = localization_config();
    end
    if nargin < 2
        showPlot = (nargout == 0);
    end
    previous = rng;
    cleanup = onCleanup(@() rng(previous)); %#ok<NASGU>
    rng(cfg.seed, 'twister');
    dict = doa.dictionary(cfg, cfg.rangeM);
    out.thetaDeg = dict.thetaDeg;
    out.config = cfg;

    validateattributes(cfg.singleDeg, {'double'}, {'scalar','finite','real'});
    validateattributes(cfg.singleGain, {'double'}, {'scalar','finite','nonzero'});
    clean = cfg.singleGain * doa.select_angles(dict, cfg.singleDeg);
    received = doa.observe(clean, cfg.snrDb);
    [out.singleDeg, out.singleScore] = doa.match(dict, received);

    count = numel(cfg.multipleDeg);
    validateattributes(cfg.pilotCount, {'double'}, {'integer','scalar','>=',count,'finite'});
    validateattributes(cfg.multipleGain, {'double'}, {'vector','finite','numel',count,'nonzero'});
    signatures = doa.select_angles(dict, cfg.multipleDeg);
    out.pilots = rand(count, cfg.pilotCount);
    signals = (signatures .* cfg.multipleGain(:).') * out.pilots;
    received = doa.observe(signals, cfg.snrDb);
    [out.multipleDeg, out.multipleScore] = doa.match(dict, received, out.pilots);

    if showPlot
        figure('Name', 'Angular localisation with a single antenna port');
        subplot(2,1,1);
        plot_scores(dict.thetaDeg, out.singleScore, out.singleDeg);
        title(sprintf('Single source at %g degrees', cfg.singleDeg));
        subplot(2,1,2);
        plot_scores(dict.thetaDeg, out.multipleScore, out.multipleDeg);
        title(sprintf('%d sources with %d known pilot symbols', count, cfg.pilotCount));
        xlabel('Candidate polar angle (degrees)');
    end
end

function plot_scores(gridDeg, score, estimates)
    lines = plot(gridDeg, score, 'LineWidth', 1.5);
    hold on;
    for k = 1:numel(estimates)
        plot(estimates(k), max(score(:,k)), 'o', 'Color', get(lines(k), 'Color'));
    end
    hold off;
    xlim([gridDeg(1) gridDeg(end)]);
    ylim([0 1.05]);
    ylabel('Normalised correlation');
    grid on;
end
