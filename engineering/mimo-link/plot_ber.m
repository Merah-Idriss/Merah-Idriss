function fig = plot_ber(out)
%PLOT_BER Separate equal-rate comparisons from the multiplexing rate change.
    cfg = out.config;
    C = numel(cfg.channels);
    fig = figure('Color','w','Name','MIMO bit error rates', ...
        'NumberTitle','off','Position',[40 40 1120 795]);
    colors = [110 113 137; 35 127 162; 32 129 106; 229 102 18; ...
              47 49 145; 181 52 75; 125 61 158]/255;
    labels = {'SISO','Alamouti 2x1','Alamouti 2x2','ZF QPSK','MMSE QPSK', ...
              'ZF 16-QAM','MMSE 16-QAM'};
    markers = {'o','^','d','s','o','^','d'};
    styles = {'--','-.','-','--','-','--','-'};
    groups = {1:5,[4 5 6 7]};
    for c = 1:C
        channel = cfg.channels{c};
        if ~strcmpi(channel,'Rayleigh')
            channel = sprintf('%s, K = %g dB',channel,cfg.KdB);
        end
        for row = 1:2
            subplot(2,C,(row-1)*C+c);
            set(gca,'YScale','log');
            hold on;
            for j=groups{row}
                v = out.ber(:,j,c);
                v(v==0) = NaN;  % No artificial floor for unobserved errors.
                plot(cfg.snrDb(:),v,'Color',colors(j,:),'LineStyle',styles{j}, ...
                    'LineWidth',1.65,'Marker',markers{j},'MarkerSize',5, ...
                    'MarkerFaceColor','w');
            end
            xlabel('Total E_s/N_0 per channel use (dB)');
            ylabel('Bit error rate');
            if row == 1
                title([channel '  |  4 bits per payload slot']);
            else
                title([channel '  |  2x2 multiplexing at 4 and 8 bits per slot']);
            end
            if numel(cfg.snrDb)>1 && max(cfg.snrDb)>min(cfg.snrDb)
                xlim([min(cfg.snrDb),max(cfg.snrDb)]);
            end
            v = out.ber(:,groups{row},:);
            low = min([0.01;v(v>0)]);
            ylim([10^floor(log10(low*0.9)),1]);
            grid on; box on;
            set(gca,'YMinorGrid','off','FontSize',10);
            legend(labels(groups{row}),'Location','southwest','FontSize',8);
        end
    end
end
