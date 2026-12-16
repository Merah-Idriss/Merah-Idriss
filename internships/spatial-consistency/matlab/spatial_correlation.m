function result = spatial_correlation(showPlot)
%SPATIAL_CORRELATION Compare a spatial field to the exponential target.
%   Average products over independent fields with known zero mean. Pairs
%   across opposite ends of the observation window are never wrapped.
    if nargin < 1
        showPlot = (nargout == 0);
    end
    oldState = rng;
    cleanup = onCleanup(@() rng(oldState));
    rng(24, 'twister');
    distanceM = 0:80;
    correlationM = 10;
    locations = [distanceM; zeros(size(distanceM))];
    z = sc.field(locations, repmat(correlationM, 1, 200), 256);
    result.lagM = 0:40;
    result.target = exp(-result.lagM / correlationM);
    result.empirical = zeros(size(result.lagM));
    for lag = result.lagM
        left = z(:, 1:end-lag);
        right = z(:, 1+lag:end);
        result.empirical(lag+1) = dot(left(:), right(:)) / (norm(left(:))*norm(right(:)));
    end
    if showPlot
        figure('Name', 'Spatial correlation');
        plot(result.lagM, result.target, '--', result.lagM, result.empirical, 'LineWidth', 1.5);
        xlabel('Separation (m)');
        ylabel('Correlation');
        legend('Exponential target', 'Sum of sinusoids');
        grid on;
    end
end
