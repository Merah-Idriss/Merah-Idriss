function [fig,D] = plotEESurface(epsilon_vec,M_label,EE,bestEpsIdx,bestMidx, ...
    bestEE,plotTitle,FS_AX,FS_LBL,FS_TTL,FS_LGD)
% PLOTEESURFACE Render a smooth display of a discrete EE grid.
% The black line and optimum use only original measurements.
if nargin<7, plotTitle = 'Energy efficiency'; end
if nargin<8, FS_AX=14; end
if nargin<9, FS_LBL=17; end
if nargin<10, FS_TTL=17; end
if nargin<11, FS_LGD=14; end
D = ee_surface_data(epsilon_vec,M_label,EE);
if nargin<6
    bestEE = D.bestEE; bestMidx = D.bestMidx; bestEpsIdx = D.bestEpsIdx;
elseif ~isequaln([bestEE bestMidx bestEpsIdx],[D.bestEE D.bestMidx D.bestEpsIdx])
    error('The supplied optimum does not match the sampled EE matrix.');
end
nM = numel(M_label);
x = D.epsilon_vec;
fig = figure('Color','w','Position',[60 60 1240 770],'Name',plotTitle, ...
    'NumberTitle','off','Renderer','painters');
ax = axes('Parent',fig,'Units','normalized','Position',[.095 .185 .84 .60], ...
    'FontSize',FS_AX,'TickLabelInterpreter','latex','LineWidth',.85, ...
    'GridAlpha',.16,'Box','on','Projection','orthographic');
hold(ax,'on'); grid(ax,'on');
if nM>1 && numel(x)>1
    surf(ax,D.xFine,D.yFine,D.Z,'FaceColor','interp','EdgeColor','none');
else
    plot3(ax,x,ones(size(x)),EE(1,:),'Color',[.77 .24 .11],'LineWidth',2);
    if nM>1
        plot3(ax,x*ones(nM,1),(1:nM).',EE,'Color',[.77 .24 .11],'LineWidth',2);
    end
end
% Muted yellow at low EE, dark red at high EE.
D.colors = interp1([0 .36 .67 1],[.92 .79 .43; .94 .57 .22; .84 .29 .14; .61 .07 .07], ...
    linspace(0,1,256),'linear');
colormap(ax,D.colors);
hS = patch(ax,'XData',nan(3,1),'YData',nan(3,1),'ZData',nan(3,1), ...
    'FaceColor',D.colors(128,:),'EdgeColor','none');
hL = plot3(ax,D.epsilonStar,(1:nM).',D.EEStar,'k-','LineWidth',3.3);
hG = plot3(ax,D.bestEpsilon,bestMidx,bestEE,'kp','MarkerFaceColor',[1 .88 .49], ...
    'LineWidth',1.8,'MarkerSize',17);
labels = cell(nM,1);
for j = 1:nM
    labels{j} = ['$' strrep(strrep(M_label{j},' ',''),'x','\times ') '$'];
end
set(ax,'XTick',x,'XTickLabel',arrayfun(@(v) sprintf('%g',v),x,'UniformOutput',false), ...
    'YTick',1:nM,'YTickLabel',labels,'XTickLabelRotation',48,'YTickLabelRotation',48);
if numel(x)>1, xlim(ax,[x(1) x(end)]); end
if nM>1, ylim(ax,[1 nM]); end
if isfinite(bestEE)
    zmin = min(EE(isfinite(EE)));
    span = max([bestEE-zmin,abs(bestEE)*.06,1e-8]);
    zlim(ax,[zmin-.025*span bestEE+.12*span]);
end
xlabel(ax,'Orthogonality threshold $\varepsilon$','Interpreter','latex','FontSize',FS_LBL);
ylabel(ax,'$M$ configuration','Interpreter','latex','FontSize',FS_LBL);
zlabel(ax,'Energy efficiency [Mbit/J]','Interpreter','latex','FontSize',FS_LBL);
view(ax,-58,22);
pbaspect(ax,[1.12 1.65 .91]);
annotation(fig,'textbox',[.025 .936 .95 .055],'String',plotTitle, ...
    'Interpreter','latex','EdgeColor','none','FontSize',FS_TTL, ...
    'HorizontalAlignment','center','VerticalAlignment','middle','FontWeight','normal');
lg = legend(ax,[hS hL hG],{'$\mathrm{EE}(\varepsilon,M)$ surface', ...
    'Best working line ($\varepsilon^{\star}(M)$)','Global maximum'}, ...
    'Interpreter','latex','FontSize',FS_LGD,'Box','on','Location','northwest');
set(lg,'Units','normalized');
p = get(lg,'Position');
p(1) = .055; p(2) = .928-p(4); set(lg,'Position',p);
drawnow;
if isfinite(bestEE)
    label = sprintf('$(M=%s,\\ \\varepsilon=%g)$',labels{bestMidx}(2:end-1),D.bestEpsilon);
    contents = {'Global optimum',label,sprintf('$\\mathrm{EE}_{\\max}=%.4f$ Mbit/J',bestEE)};
    rect = [max(p(1)+p(3)+.025,.35) .802 .239 .126];
    annotation(fig,'textbox',rect,'String',contents,'Interpreter','latex', ...
        'FontSize',FS_LGD,'FontWeight','normal','HorizontalAlignment','center', ...
        'VerticalAlignment','middle','BackgroundColor','w','LineWidth',.9);
    % Independent leader. It starts at the edge facing the marker, outside
    % the white caption. This prevents a line crossing the numerical value.
    drawnow;
    pt = project_point(ax,D.bestEpsilon,bestMidx,bestEE);
    if pt(1) > rect(1)+rect(3)+.025
        tail = [rect(1)+rect(3)+.004 rect(2)+.32*rect(4)];
    else
        tail = [rect(1)+.5*rect(3) rect(2)-.005];
    end
    delta = pt-tail;
    if all(isfinite(pt)) && all(pt>0 & pt<1) && pt(2)<rect(2) && norm(delta)>.04
        tip = pt - .017*delta/norm(delta);
        annotation(fig,'arrow',[tail(1) tip(1)],[tail(2) tip(2)], ...
            'LineWidth',1.2,'HeadLength',7,'HeadWidth',7,'Color',[.15 .15 .15]);
    end
else
    annotation(fig,'textbox',[.40 .81 .48 .10],'String','No finite EE samples', ...
        'EdgeColor','none','FontSize',FS_LGD);
end
hold(ax,'off');
end

function pt = project_point(ax,x,y,z)
% Ask MATLAB to project the data coordinate into normalized axes coordinates.
tmp = text(ax,x,y,z,' ','Units','data','Visible','off','HandleVisibility','off');
set(tmp,'Units','normalized');
v = get(tmp,'Position');
delete(tmp);
pos = get(ax,'Position');
pt = pos(1:2)+v(1:2).*pos(3:4);
end
