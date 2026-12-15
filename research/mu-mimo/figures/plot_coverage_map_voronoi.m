function plot_coverage_map_voronoi(BS_locs, Vinner, coverageVals, figTitle)
% plot_coverage_map_voronoi
% ------------------------------------------------------------
% coverageVals: [N_BS x 1], typically targets.per_bs_mean_coverage
% ------------------------------------------------------------

N_BS = min(size(BS_locs,2), numel(Vinner.C));
coverageVals = coverageVals(:);

figure('Color','w');
hold on; axis equal; box on;

for b = 1:N_BS
    ids = Vinner.C{b};
    if isempty(ids) || numel(ids) < 3 || any(isnan(ids))
        continue;
    end

    xy = Vinner.V(ids, :);
    if b <= numel(coverageVals) && isfinite(coverageVals(b))
        patch(xy(:,1), xy(:,2), coverageVals(b), ...
            'EdgeColor', [0.5 0.5 0.5], ...
            'LineWidth', 1.0);
    else
        patch(xy(:,1), xy(:,2), 0, ...
            'EdgeColor', [0.5 0.5 0.5], ...
            'LineWidth', 1.0);
    end
end

plot(BS_locs(1,1:N_BS), BS_locs(2,1:N_BS), 'ko', ...
    'MarkerFaceColor', 'w', 'MarkerSize', 7, 'LineWidth', 1.2);

colormap(parula);
cb = colorbar;
cb.Label.String = 'Coverage probability';

caxis([0 1]);
grid on;
xlabel('x [m]');
ylabel('y [m]');
title(figTitle, 'Interpreter','latex');

hold off;
end
