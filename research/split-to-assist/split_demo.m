function out = split_demo(showPlot)
%SPLIT_DEMO Compare allocation fractions for two queues serving one file.
%   Fixed peak rates isolate the queueing effect. Each column is a design.
%   The background traffic and the additional stream are in Mbit/s.
    if nargin<1, showPlot=true; end
    beta = 0:.01:1;
    links.ue = [1;1];
    links.toUE = sparse([1 1]);
    links.fraction = [1-beta; beta];
    peak = [24;9]*ones(size(beta));
    background = [13;1];
    volume = 6;
    loadByLink = (background+volume*links.fraction)./peak;
    assert(all(loadByLink(:)<1),'A saturated station has no steady PS rate.');
    effective = peak.*(1-loadByLink);
    bounds = fileRateMetrics(links,effective,1,peak);
    % This envelope conditions on a busy server. A tagged user's service
    % event is a different conditioning event. It is not substituted here.
    both = beta>0 & beta<1;
    busyUpper = nan(size(beta));
    busyUpper(both) = conditionalActivity('upper',loadByLink(1,both), ...
        loadByLink(2,both),'load_dependent');
    assert(all(bounds.tightLower<=bounds.tightUpper+1e-10));
    assert(all(abs(bounds.tightLower([1 end])-bounds.tightUpper([1 end]))<1e-10));
    out = struct('fraction',beta,'rate',bounds,'load',loadByLink,'busyUpper',busyUpper);
    if showPlot
        figure('Color','w');
        plot(beta,bounds.tightLower,'LineWidth',2,'Color',[.18 .19 .57]); hold on;
        plot(beta,bounds.tightUpper,'--','LineWidth',2,'Color',[.91 .43 .08]);
        xlabel('Fraction sent by the helper'); ylabel('File throughput bound (Mbit/s)');
        legend('Lower','Upper','Location','best'); grid on; box off;
    end
end
