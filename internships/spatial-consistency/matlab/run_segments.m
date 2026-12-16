function segments = run_segments(cfg)
%RUN_SEGMENTS Refresh scattering geometry on quasi-stationary intervals.
%   Each cell is a complete experiment with global times in seconds.
%   Adjacent intervals share one position, but carry distinct ray states.
%   Keep both endpoints to inspect the effect of reinitialisation.
    if nargin == 0
        cfg = spatial_config('track');
    end
    validateattributes(cfg.trackM, {'double'}, {'scalar','finite','positive','real'});
    speed = norm(cfg.velocityMps);
    if speed == 0
        error('sc:Velocity', 'A segmented track requires motion.');
    end
    targetM = 0.5*sqrt(mean(cfg.correlationM.^2));
    count = max(1, round(cfg.trackM/targetM));
    local = cfg;
    local.trackM = cfg.trackM/count;
    segments = cell(1, count);
    for index = 1:count
        startS = (index-1)*local.trackM/speed;
        local.rxM = cfg.rxM + cfg.velocityMps*startS;
        run = run_spatial_consistency(local, false);
        run.timeS = run.timeS + startS;
        run.midpointS = run.midpointS + startS;
        segments{index} = run;
    end
end
