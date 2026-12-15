function figs = plot_globecom_final_metrics_from_file(inFile,outDir)
% PLOT_GLOBECOM_FINAL_METRICS_FROM_FILE Replot either combined MAT or CSV.
if nargin<1 || isempty(inFile)
    inFile = fullfile(fileparts(which('setup_project')),'results','eps','globecom_final_metrics.mat');
    if ~exist(inFile,'file'), inFile = strrep(inFile,'.mat','.csv'); end
end
if nargin<2, outDir = fileparts(inFile); end
if isempty(outDir), outDir = pwd; end
[~,~,ext] = fileparts(inFile);
if strcmpi(ext,'.csv')
    T = readtable(inFile);
else
    d = load(inFile);
    if isfield(d,'T') && istable(d.T)
        T = d.T;
    elseif isfield(d,'T_EE_active_overall')
        T = [d.T_EE_active_overall d.T_sumREff_active_stable(:,2) ...
            d.T_Pcov_user_stable(:,2) d.T_sumCbar_stable(:,2)];
    else
        T = d;
    end
end
x = T.epsilon(:);
navy = [0.07 .25 .44]; teal = [.02 .48 .46]; red = [.72 .22 .12];
figs = gobjects(2,1);
for k = 1:2
    figs(k) = figure('Color','w','Position',[80 90 1030 625]);
    ax = axes('Parent',figs(k),'FontSize',17,'TickLabelInterpreter','latex', ...
        'LineWidth',1.1,'Box','on','XTick',unique(x),'GridAlpha',.16);
    hold(ax,'on'); grid(ax,'on');
    if k==1
        plot(ax,x,T.EE_active_overall_MbitJ,'o-','LineWidth',2.4,'Color',navy, ...
            'MarkerFaceColor','w','MarkerSize',8);
        ylabel(ax,'Energy efficiency [Mbit/J]','Interpreter','latex','FontSize',20);
        legend(ax,{'Active-cell coverage, overall'},'Interpreter','latex', ...
            'FontSize',16,'Location','best');
        stem = 'EE_active_overall';
    else
        yyaxis(ax,'left');
        h1 = plot(ax,x,T.sum_Reff_active_stable_Mbps,'o-','LineWidth',2.4, ...
            'MarkerSize',8,'Color',navy,'MarkerFaceColor','w');
        h2 = plot(ax,x,T.sum_Cbar_stable_Mbps,'s--','LineWidth',2.4, ...
            'MarkerSize',8,'Color',teal,'MarkerFaceColor','w');
        ylabel(ax,'Throughput [Mbps]','Interpreter','latex','FontSize',20);
        ax.YAxis(1).Color = navy;
        yyaxis(ax,'right');
        h3 = plot(ax,x,T.mean_Pcov_user_stable,'d-.','LineWidth',2.4, ...
            'MarkerSize',8,'Color',red,'MarkerFaceColor','w');
        ylabel(ax,'Coverage probability','Interpreter','latex','FontSize',20);
        ax.YAxis(2).Color = red;
        legend(ax,[h1 h2 h3],{'$\sum_{\mathbf{x}\in\phi}R^{\mathrm{eff}}_{\mathbf{x}}$', ...
            '$\sum_{\mathbf{x}\in\phi}\bar{C}_{\mathbf{x}}$', ...
            '$\frac{1}{|\phi|}\sum_{\mathbf{x}\in\phi}\mathbf{P}^{\mathrm{cov}}_{\mathbf{x}}$'}, ...
            'FontSize',17,'Interpreter','latex','Location','best');
        stem = 'throughput_coverage_stable';
    end
    xlabel(ax,'Orthogonality threshold $\varepsilon$','FontSize',20,'Interpreter','latex');
    if max(x)>min(x), xlim(ax,[min(x) max(x)]); end
    hold(ax,'off');
    save_publication_figure(figs(k),outDir,stem);
end
end
