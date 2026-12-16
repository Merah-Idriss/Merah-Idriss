function fig = plotResults(out)
%PLOTRESULTS Compare angular accuracy and success probability by direction.
%   fig = esprit.plotResults(out) returns the figure for further editing.
%   The second panel uses a logarithmic axis with RMSE in degrees.

    cfg = out.cfg;
    L = numel(cfg.anglesDeg);
    [snrDb, order] = sort(cfg.snrDb);
    labels = arrayfun(@(x) sprintf('%g deg', x), cfg.anglesDeg, ...
                      'UniformOutput', false);
    colors = [0.09 0.34 0.67; 0.02 0.54 0.47; 0.83 0.32 0.12; ...
              0.49 0.28 0.69; 0.67 0.46 0.02; 0.66 0.18 0.39];
    markers = 'os^dv>';
    fig = figure('Name', 'LS-ESPRIT', 'NumberTitle', 'off', ...
                 'Color', 'white', 'Position', [60, 100, 1120, 445]);

    for panel = 1:2
        ax = subplot(1, 2, panel);
        hold(ax, 'on');
        if panel == 1
            values = out.successProbability;
        else
            values = out.rmseDeg;
            if all(values(:) > 0)
                set(ax, 'YScale', 'log');
            end
        end
        for j = 1:L
            style = 1 + mod(j - 1, size(colors, 1));
            plot(ax, snrDb, values(order, j), '-', 'Color', colors(style, :), ...
                 'Marker', markers(style), 'MarkerSize', 5, 'LineWidth', 1.7);
        end
        if panel == 1
            names = labels;
            if L > 1
                plot(ax, snrDb, out.jointSuccessProbability(order), 'k--', ...
                     'LineWidth', 1.5);
                names{end+1} = 'All sources';
            end
            title(ax, sprintf('Within %g deg of the true angle', cfg.toleranceDeg));
            ylabel(ax, 'Success probability');
            ylim(ax, [-0.025, 1.035]);
            set(ax, 'YTick', 0:0.2:1);
            legend(ax, names, 'Location', 'southeast', 'Box', 'off');
        else
            title(ax, 'Angular estimation error');
            ylabel(ax, 'RMSE (degrees)');
            legend(ax, labels, 'Location', 'northeast', 'Box', 'off');
        end
        xlabel(ax, 'SNR (dB)');
        if snrDb(end) > snrDb(1)
            xlim(ax, [snrDb(1), snrDb(end)]);
        end
        set(ax, 'FontSize', 11, 'Box', 'off', 'TickDir', 'out', ...
            'LineWidth', 0.9, 'GridColor', [0.79 0.84 0.89], ...
            'GridAlpha', 0.65, 'XGrid', 'off', 'YGrid', 'on');
        hold(ax, 'off');
    end
end
