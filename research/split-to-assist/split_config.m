function p = split_config()
%SPLIT_CONFIG Small reproducible network for studying BS and I-TRP file splits.
%   The network size and sample counts are intentionally small. The example
%   tests the coupled solver without attempting to recreate a paper figure.

    here = fileparts(mfilename('fullpath'));
    previous = path;
    restore = onCleanup(@() path(previous)); %#ok<NASGU>
    addpath(fullfile(here, 'simulator'));
    p = defaultParams('smoke');
    p.geometry.backend = 'icc2026_portable';
    p.compute.parallel = false;
    p.precoders = {'MF'};
    p.activities = {'upper', 'marginal', 'lower'};
    p.activity.upperBound = 'markov_rates';
    p.activity.endpointPolicy = 'physical';
    p.omega = [0 .25 .5 .65 .75 1];  % BS fraction beta in the preprint
    p.plot.comparisonFigures = false;
    p.plot.saveFigures = false;

    % Use light traffic for the small arrays in the demonstration.
    p.traffic.filesPerUEPerSecond = 0.01;
    p.traffic.rho_d = p.lambda_UE * p.traffic.filesPerUEPerSecond * ...
                      p.traffic.meanFileBits;
end
