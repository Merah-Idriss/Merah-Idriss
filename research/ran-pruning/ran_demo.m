function report = ran_demo(showPlot)
%RAN_DEMO Compare all single-site removals with a synthetic eight-site network.
%   REPORT = RAN_DEMO(false) omits graphics. The scalar link model matches
%   network.py at peak demand. Index 1 here corresponds to site 0 in Python.
    if nargin < 1, showPlot = true; end
    xy = [.17 .18; .47 .12; .82 .25; .25 .48; .58 .54; .16 .83; .53 .88; .87 .78];
    side = 20;
    [x,y] = meshgrid(((1:side)-.5)/side);
    % Integrate a smooth hotspot over equal-area pixels. Keep these weights
    % fixed across candidate layouts, even when their serving site changes.
    demand = (86 + 420 * exp(-((x(:)-.62).^2+(y(:)-.38).^2)/.025))/side^2;
    d2 = (x(:)-xy(:,1)').^2 + (y(:)-xy(:,2)').^2 + .06^2;
    gains = (.23./sqrt(d2)).^3.4;
    removed = (0:size(xy,1))';
    coverage = zeros(size(removed)); edge = coverage; loadMax = coverage;
    for k = 1:numel(removed)
        active = find((1:size(xy,1)) ~= removed(k));
        state = solve_load(gains(:,active), demand, 12, 3, .08, 3);
        coverage(k) = state.coverage;
        edge(k) = state.edge;
        loadMax(k) = max(state.offered);
    end
    feasible = loadMax < 1 & coverage >= .88*coverage(1) & edge >= .6*edge(1);
    report = table(removed,coverage,edge,loadMax,feasible);
    if showPlot
        figure('Color','w');
        bar(removed,edge,'FaceColor',[.18 .19 .57]); hold on;
        plot([-.5 8.5],.60*[edge(1) edge(1)],'--','Color',[.85 .36 .05]);
        xlabel('Removed site (0 = all sites installed)'); ylabel('Demand-weighted P05 (Mbit/s)');
        grid on; box off;
    end
end
