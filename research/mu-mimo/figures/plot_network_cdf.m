function xq = plot_network_cdf(cap_stats, percentile)
% Plot network ergodic throughput CDF with guide lines (old MATLAB compatible)
% Returns the quantile value xq.

    if ~isfield(cap_stats,'network_ergodic_cdf') || isempty(cap_stats.network_ergodic_cdf)
        error('cap_stats.network_ergodic_cdf is missing/empty. Build it before plotting.');
    end
    pair = cap_stats.network_ergodic_cdf;   % [x, F(x)]
    if size(pair,2) ~= 2
        error('network_ergodic_cdf must be an Nx2 array: [x, F(x)].');
    end
    xs = pair(:,1);  Fs = pair(:,2);
    q  = 1 - percentile/100;

    % Compute inverse quantile robustly
    xq = inv_cdf_step(xs, Fs, q);

    % Plot main CDF
    figure; hold on; grid on; box on;
    plot(xs, Fs, 'LineWidth', 2, 'DisplayName', 'Network ergodic CDF');

    % Overlay per-realization curves if available
    if isfield(cap_stats,'network_ergodic_cdf_per_real') && ~isempty(cap_stats.network_ergodic_cdf_per_real)
        per_real = cap_stats.network_ergodic_cdf_per_real; % cell{r} -> [x, F(x)]
        for r = 1:numel(per_real)
            pr = per_real{r};
            if ~isempty(pr) && size(pr,2) == 2
                plot(pr(:,1), pr(:,2), '-', 'LineWidth', 0.75, 'Color', [0.6 0.6 0.6], ...
                     'DisplayName', sprintf('Realization %d', r));
            end
        end
    end

    % Axis labels/title
    xlabel('Throughput x');    % set units if you store in Mbps: 'Throughput x (Mbps)'
    ylabel('F(x)');
    title(sprintf('Network ergodic throughput CDF and %d%%-tile', percentile));

    % Draw horizontal & vertical guides (compat for old MATLAB)
    xl = [min(xs) max(xs)];
    yl = [min(Fs) max(Fs)];
    plot(xl, [q q], 'k--', 'LineWidth', 1);                % horizontal at q
    plot([xq xq], yl, 'k--', 'LineWidth', 1);              % vertical at xq

    % Add text labels near the guides
    dx = 0.02*(xl(2)-xl(1));
    dy = 0.02*(yl(2)-yl(1));
    text(xl(1)+dx, q+dy, sprintf('q = %.3f', q), 'Color','k');
    text(xq+dx, yl(1)+0.05*(yl(2)-yl(1)), sprintf('F^{-1}(q) = %.3f', xq), ...
         'Color','k', 'Rotation',90, 'VerticalAlignment','bottom');

    legend('Location','southeast');
end
