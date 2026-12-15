function save_publication_figure(fig,outDir,stem)
% Use a fixed page equal to the on-screen figure, including annotation margins.
if ~exist(outDir,'dir'), mkdir(outDir); end
drawnow;
oldUnits = get(fig,'Units');
set(fig,'Units','inches');
pos = get(fig,'Position');
set(fig,'PaperUnits','inches','PaperSize',pos(3:4), ...
    'PaperPosition',[0 0 pos(3:4)],'PaperPositionMode','manual','InvertHardcopy','off');
set(fig,'Units',oldUnits);
print(fig,fullfile(outDir,[stem '.pdf']),'-dpdf','-painters');
print(fig,fullfile(outDir,[stem '.png']),'-dpng','-r240');
savefig(fig,fullfile(outDir,[stem '.fig']));
end
