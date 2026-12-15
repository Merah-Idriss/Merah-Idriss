function cfg = mimo_config(profile)
%MIMO_CONFIG Reproducible simulation settings. Run from the project root.
    if nargin == 0, profile = 'quick'; end
    cfg.seed = 2305;
    cfg.profile = profile;
    cfg.rolloff = 0.5;
    cfg.span = 16;
    cfg.sps = 2;
    cfg.symbolRate = 100e6;        % pulse slots/s, as in Session 5
    cfg.pilots = 10;              % total pilot slots across both antennas
    cfg.KdB = 6;
    cfg.channels = {'Rayleigh','Rician'};
    cfg.csi = 'ls';               % 'perfect' keeps the same frame and pilots
    cfg.snrDb = 0:4:24;           % total Es/N0 per payload slot
    cfg.batch = 100;
    cfg.verbose = true;
    switch lower(profile)
        case 'quick'
            cfg.frames = 400;
            cfg.slots = 64;
        case 'study'
            cfg.frames = 12000;
            cfg.slots = 96;
            cfg.snrDb = 0:3:24;
        case 'lab'
            cfg.frames = 100;
            cfg.slots = 1000;     % original payload duration
            cfg.snrDb = 20;
        otherwise
            error('mimo:Profile','Use quick, study or lab.');
    end
end
