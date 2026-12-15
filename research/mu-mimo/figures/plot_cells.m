function plot_cells(ax, Vor, rho, varargin)
% Plot Voronoi cells; print loads inside each cell.
% Options:
%   'face'  : single [1x3] or array [N x 3]
%   'edge'  : [1x3]
%   'alpha' : scalar
%
% Uses outer-scope flag USE_LATEX from parent function.

p = inputParser;
addParameter(p,'face',[0.85 0.9 1.0]);
addParameter(p,'edge',[0.2 0.2 0.2]);
addParameter(p,'alpha',0.3);
parse(p,varargin{:});
face = p.Results.face; edgec = p.Results.edge; falpha = p.Results.alpha;

N = numel(Vor.C);
for b = 1:N
    idx = Vor.C{b};
    if isempty(idx), continue; end
    poly = Vor.V(idx, :);

    % face color (per-cell or single)
    if size(face,1) == N
        fcol = face(b,:);
    else
        fcol = face(1,:);
    end

    % polygon
    patch('Parent',ax, 'XData',poly(:,1), 'YData',poly(:,2), ...
          'FaceColor',fcol, 'FaceAlpha',falpha, 'EdgeColor',edgec, 'LineWidth',0.8);

    % centroid
    c = mean(poly,1);

    % load label inside cell
    if evalin('caller','USE_LATEX')
        tstr = sprintf('\\rho_{%d}=%.2f', b, rho(b));
        text(ax, c(1), c(2), tstr, ...
             'Interpreter','latex', 'HorizontalAlignment','center', ...
             'VerticalAlignment','middle', 'FontSize',9, 'FontWeight','bold', ...
             'Color',[0.10 0.10 0.10], 'Clipping','on');
    else
        % plain, TeX/none-safe text (no backslashes/underscores)
        tstr = sprintf('rho_%d = %.2f', b, rho(b));
        text(ax, c(1), c(2), tstr, ...
             'Interpreter','none', 'HorizontalAlignment','center', ...
             'VerticalAlignment','middle', 'FontSize',9, 'FontWeight','bold', ...
             'Color',[0.10 0.10 0.10], 'Clipping','on');
    end
end
end
