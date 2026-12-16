function study = run_track_study(showPlot)
%RUN_TRACK_STUDY Compare each metre of the defense route with the first.
%   S = RUN_TRACK_STUDY(false) returns a small summary of all 25 segments.
%   The 9-by-4 MIMO responses are released after each covariance estimate.
%   This is a new channel realisation with the defense route and bandwidth.
    if nargin == 0
        showPlot = (nargout == 0);
    end
    cfg = spatial_config('defense');
    [~, study] = run_segments(cfg, false);
    study.config = cfg;
    if showPlot
        figure('Name', 'Spatial consistency along the 25 m route');
        subplot(2,1,1);
        plot(study.startM, study.similarity, 'o-', 'LineWidth', 1.5);
        ylabel('Covariance similarity');
        ylim([0 1.05]);
        grid on;
        subplot(2,1,2);
        plot(study.startM, 1e9*study.meanDelaySpreadS, 'o-', 'LineWidth', 1.5);
        xlabel('Distance to the first segment (m)');
        ylabel('Mean RMS delay spread (ns)');
        grid on;
    end
end
