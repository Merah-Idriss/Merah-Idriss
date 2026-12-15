function [D,figs] = plot_EE_surface_from_VM_data(source,metric,outDir)
% PLOT_EE_SURFACE_FROM_VM_DATA Replot a VM MAT file or a struct from memory.
%   plot_EE_surface_from_VM_data
%   plot_EE_surface_from_VM_data('run.mat','EE_user_stable_MbitJ')
%   plot_EE_surface_from_VM_data(struct('EE_mat',EE_mat,'epsilon_vec',epsilon_vec,...
%       'M_V_vec',M_V_vec,'M_H_vec',M_H_vec))
root = fileparts(which('setup_project'));
if nargin<1 || isempty(source)
    source = fullfile(root,'results','M','simSweep_PHY_MAC_MUMIMO_unpooled_EE_M_eps_scaled.mat');
end
if nargin<3 || isempty(outDir), outDir = fullfile(root,'results','figures'); end
if isstruct(source), s = source; else, s = load(source); end
if isfield(s,'simSweep'), s = s.simSweep; end
if nargin<2 || isempty(metric)
    if isfield(s,'EE_mat'), metric = 'EE_mat'; else, metric = 'EE_active_MbitJ'; end
end
metric = char(metric);
if ~isfield(s,metric), error('EE matrix "%s" is missing from the input.',metric); end
if ~isfield(s,'M_V_vec') && isfield(s,'M_V'), s.M_V_vec = s.M_V; end
if ~isfield(s,'M_H_vec') && isfield(s,'M_H'), s.M_H_vec = s.M_H; end
v = s.M_V_vec(:);
h = s.M_H_vec(:);
if numel(v)~=numel(h), error('M_V and M_H must have the same number of entries.'); end
x = s.epsilon_vec(:).';
EE = s.(metric);
if size(EE,1)~=numel(v) && isequal(size(EE),[numel(x) numel(v)])
    EE = EE.';
end
[~,order] = sort(v.*h,'ascend');
v = v(order); h = h(order);
if size(EE,1)~=numel(v) || size(EE,2)~=numel(x)
    error('Antenna configuration and threshold counts do not match the EE matrix.');
end
EE = EE(order,:);
[x,kOrder] = sort(x);
EE = EE(:,kOrder);
y = (1:numel(v)).';
label = arrayfun(@(a,b) sprintf('%d x %d',a,b),v,h,'UniformOutput',false);
[val,mm,k] = findBestFinite(EE);
caption = strrep(strrep(strrep(metric,'_MbitJ',''),'EE_',''),'_',' ');
caption = strrep(strrep(caption,'active','active-cell'),'user','present-user');
if strcmp(metric,'EE_mat'), caption = 'Selected grid'; end
if isempty(strfind(metric,'stable')) && ~strcmp(metric,'EE_mat')
    caption = [caption ' overall'];
end
ttl = ['Energy efficiency, ' caption];
figs = gobjects(3,1);
[figs(1),D] = plotEESurface(x,label,EE,k,mm,val,ttl,15,18,18,14);
D.M_V_vec = v.';
D.M_H_vec = h.';
D.metric = metric;
if isfield(s,'throughputScale'), D.throughputScale = s.throughputScale; end
printBestEE(caption,val,mm,k,x,v,h,v.*h);
if ~exist(outDir,'dir'), mkdir(outDir); end
save(fullfile(outDir,[metric '_plotData.mat']),'-struct','D');
save_publication_figure(figs(1),outDir,[metric '_surface']);

% Index columns leave the sampled epsilon values equally spaced on the map.
figs(2) = figure('Color','w','Position',[50 60 1060 680]);
ax = axes('Parent',figs(2),'FontSize',15,'TickLabelInterpreter','latex');
im = imagesc(ax,1:numel(x),y,EE);
set(im,'AlphaData',double(isfinite(EE)));
set(ax,'YDir','normal','YTick',y,'YTickLabel',label,'XTick',1:numel(x), ...
    'XTickLabel',arrayfun(@(z) sprintf('%g',z),x,'UniformOutput',false));
colormap(ax,D.colors);
cb = colorbar(ax);
cb.Label.String = 'Energy efficiency [Mbit/J]';
hold(ax,'on');
[~,path] = ismember(D.epsilonStar,x);
path(path==0) = NaN;
plot(ax,path,y,'k-','LineWidth',2.8);
plot(ax,k,mm,'kp','MarkerSize',17,'MarkerFaceColor',[1 .88 .49]);
xlabel(ax,'Orthogonality threshold $\varepsilon$','Interpreter','latex','FontSize',18);
ylabel(ax,'$M$ configuration','Interpreter','latex','FontSize',18);
title(ax,ttl,'FontWeight','normal','Interpreter','latex');
save_publication_figure(figs(2),outDir,[metric '_heatmap']);

% The slices join the measured points at fixed M with straight segments.
figs(3) = figure('Color','w','Position',[50 60 1170 690]);
ax = axes('Parent',figs(3),'FontSize',15,'TickLabelInterpreter','latex','XTick',x);
hold(ax,'on'); grid(ax,'on'); box(ax,'on');
colors = parula(numel(v)+2);
for j=1:numel(v)
    plot(ax,x,EE(j,:),'LineWidth',2.1,'Color',colors(j,:), ...
        'DisplayName',sprintf('$M=%d\\times%d$',v(j),h(j)));
end
plot(ax,D.bestEpsilon,D.bestEE,'kp','MarkerSize',16,'MarkerFaceColor',[1 .88 .49], ...
    'DisplayName','Global maximum');
xlabel(ax,'Orthogonality threshold $\varepsilon$','Interpreter','latex','FontSize',18);
ylabel(ax,'Energy efficiency [Mbit/J]','Interpreter','latex','FontSize',18);
title(ax,ttl,'Interpreter','latex','FontWeight','normal');
legend(ax,'Location','eastoutside','Interpreter','latex','FontSize',14);
save_publication_figure(figs(3),outDir,[metric '_slices']);
end
