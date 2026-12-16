function cfg = spatial_config(preset)
%SPATIAL_CONFIG Parameters of the urban microcell line-of-sight experiment.
%   Use 'quick' for a short path, 'track' for the 50 m internship scenario.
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
    switch lower(preset)
        case 'quick'
            cfg.trackM = 2;
        case 'track'
            cfg.trackM = 50;
        otherwise
            error('sc:Preset', 'Choose quick or track.');
    end
end
