function out = run_spatial_consistency(cfg, showPlot)
%RUN_SPATIAL_CONSISTENCY Wideband MIMO response along a straight track.
%   OUT = RUN_SPATIAL_CONSISTENCY(SPATIAL_CONFIG('track'), false) runs
%   the 50 m path. No inputs selects the two-metre example.
%   OUT.H is [receive antenna, transmit antenna, frequency, time].
    if nargin < 1
        cfg = spatial_config();
    end
    if nargin < 2
        showPlot = (nargout == 0);
    end
    validate_config(cfg);
    oldState = rng;
    cleanup = onCleanup(@() rng(oldState));
    rng(cfg.seed, 'twister');

    % At most a quarter wavelength of motion per sample, including both ends.
    cfg.wavelengthM = 3e8 / cfg.carrierHz;
    speedMps = norm(cfg.velocityMps);
    steps = ceil(4*cfg.trackM / cfg.wavelengthM);
    t = 0;
    if steps > 0
        t = linspace(0, cfg.trackM/speedMps, steps + 1);
    end
    rx = cfg.rxM + cfg.velocityMps*t;
    if any(vecnorm(rx - cfg.txM) <= eps)
        error('sc:Geometry', 'Transmitter and receiver positions must differ.');
    end
    tones = (1:cfg.toneCount) - (cfg.toneCount+1)/2;
    frequencyHz = tones * (cfg.bandwidthHz/cfg.toneCount);

    lsp = sc.large_scale(cfg, rx);
    cluster = sc.clusters(cfg, lsp);
    rays = sc.rays(cfg, cluster);
    out = sc.track(cfg, rx, lsp, rays, frequencyHz);
    out.config = cfg;
    out.timeS = t;
    out.rxM = rx;
    out.frequencyOffsetHz = frequencyHz;
    out.dopplerHz = zeros(size(out.delayS, 1), 0);
    if steps > 0
        out.dopplerHz = -cfg.carrierHz * diff(out.delayS, 1, 2) ./ diff(t);
    end
    out.midpointS = (t(1:end-1) + t(2:end))/2;
    out.clusterId = [0 rays.cluster];
    out.initialClusters = cluster;
    out.lastScattererM = rays.lastM;
    out.largeScale = lsp;
    if showPlot && steps > 0
        figure('Name', '5G channels along a receiver track');
        subplot(2,1,1);
        plot(t, 1e9*out.rmsDelayS, 'LineWidth', 1.5);
        ylabel('RMS delay spread (ns)');
        grid on;
        subplot(2,1,2);
        [~, strongest] = max(out.power(2:end,1));
        plot(out.midpointS, out.dopplerHz([1 strongest+1],:).', 'LineWidth', 1.5);
        xlabel('Time (s)');
        ylabel('Doppler shift (Hz)');
        legend('Direct', 'Strongest initial diffuse ray');
        grid on;
    end
end

function validate_config(cfg)
    validateattributes(cfg.trackM, {'double'}, {'scalar','real','finite','nonnegative'});
    for name = {'carrierHz','bandwidthHz'}
        validateattributes(cfg.(name{1}), {'double'}, {'real','scalar','positive','finite'});
    end
    for name = {'toneCount','clusterCount','sinusoids'}
        validateattributes(cfg.(name{1}), {'double'}, {'scalar','integer','positive','finite'});
    end
    for name = {'txM','rxM','velocityMps'}
        validateattributes(cfg.(name{1}), {'double'}, {'size',[3 1],'real','finite'});
    end
    for name = {'txShape','rxShape'}
        validateattributes(cfg.(name{1}), {'double'}, {'size',[1 2],'integer','positive','finite'});
    end
    for name = {'rollRad','slantRad'}
        validateattributes(cfg.(name{1}), {'double'}, {'scalar','real','finite'});
    end
    validateattributes(cfg.correlationM, {'double'}, {'size',[1 7],'positive','real','finite'});
    if cfg.trackM > 0 && norm(cfg.velocityMps) == 0
        error('sc:Velocity', 'A nonzero velocity is required for a distance-defined track.');
    end
end
