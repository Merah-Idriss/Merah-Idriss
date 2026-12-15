function plot_network_with_voronoi(BS_positions, UE_positions, VoronoiCells, rho, coverage, throughput, title_str)
% Plots BS Voronoi diagram, UE positions, cell loads and global KPIs.
% Inputs:
%   BS_positions  - [3 x N_BS] (x;y;h)
%   UE_positions  - [3 x N_UE] (x;y;h)
%   VoronoiCells  - Struct with fields V, C (from bounded Voronoi polygons)
%   rho           - [N_BS x 1] load per BS
%   coverage      - scalar coverage value [0,1]
%   throughput    - scalar throughput value
%   title_str     - title to display

    hold off;
    N_BS = size(BS_positions, 2);

    % Plot Voronoi cells
    for b = 1:N_BS
        indices = VoronoiCells.C{b};
        if ~isempty(indices)
            poly = VoronoiCells.V(indices, :);
            fill(poly(:,1), poly(:,2), [0.8 0.9 1], 'EdgeColor', 'k', 'FaceAlpha', 0.3);
            hold on;
            % Annotate load
            centroid = mean(poly, 1);
            text(centroid(1), centroid(2), sprintf('%.2f', rho(b)), ...
                'HorizontalAlignment', 'center', 'FontSize', 18, 'FontWeight', 'bold');
        end
    end

    % Plot BS positions
    plot(BS_positions(1,:), BS_positions(2,:), 'ro', 'MarkerFaceColor', 'r', 'DisplayName', 'BS');

    % Plot UE positions
    X = UE_positions(1,:,:);
    Y = UE_positions(2,:,:);
    plot(X(:), Y(:), 'b.', 'DisplayName', 'UE');

    % Add KPIs
    kpi_text = sprintf('Coverage = %.1f%%\\newlineThroughput = %.1f Mbps', 100 * coverage, throughput/1e6);
    annotation('textbox', [0.02, 0.85, 0.2, 0.1], 'String', kpi_text, ...
        'FitBoxToText', 'on', 'BackgroundColor', 'w', 'EdgeColor', 'k', 'FontSize', 14);

    % Final figure setup
    axis equal;
    xlabel('X [m]');
    ylabel('Y [m]');
    title(title_str, 'Interpreter', 'none');
    legend('Location', 'best');
    grid on;
    drawnow;
end
