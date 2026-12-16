function cfg = spatial_config(preset)
%SPATIAL_CONFIG Parameters of the urban microcell line-of-sight experiment.
%   Use 'quick' for a short path, 'track' for the 50 m internship scenario.
%   'defense' uses the 25 m route and radio settings from the slides.
%   Positions are Cartesian in metres. Arrays are [vertical horizontal].
    if nargin == 0
        preset = 'quick';
    end
    cfg.seed = 24;
    cfg.carrierHz = 9e9;
    cfg.bandwidthHz = 20e6;
    cfg.toneCount = 9;
    cfg.txM = [0; 0; 10];
    cfg.rxM = [30; 30; 1.7];
    cfg.velocityMps = -(20 / 3.6) * [1; 1; 0] / sqrt(2);
    cfg.txShape = [2 2];
    cfg.rxShape = [3 3];
    cfg.rollRad = 25 * pi / 180;
    cfg.slantRad = pi / 4;
    cfg.clusterCount = 12;
    cfg.sinusoids = 800;
    cfg.correlationM = [10 15 7 8 8 12 12];
    cfg.segmentM = [];          % Empty selects half the RMS correlation distance
    switch lower(preset)
        case 'quick'
            cfg.trackM = 2;
        case 'track'
            cfg.trackM = 50;
        case 'defense'
            cfg.trackM = 25;
            cfg.segmentM = 1;
            cfg.rxM = [50; 100; 1.7];
            cfg.velocityMps = [0; 10/3.6; 0];
            cfg.carrierHz = 3.5e9;
            cfg.bandwidthHz = 18e6;
            cfg.toneCount = 600;    % 30 kHz spacing
        otherwise
            error('sc:Preset', 'Choose quick, track or defense.');
    end
end
