function cfg = config()
%CONFIG Parameters of the original three-source ESPRIT experiment.
%   Modify fields on the returned structure before calling esprit.runStudy.
%   For a short run, set cfg.numTrials = 25.

    % Array geometry, with angles measured from broadside.
    cfg.numSensors    = 10;
    cfg.anglesDeg     = [-20, 15, 60];
    cfg.carrierHz     = 5e9;
    cfg.spacingLambda = 0.47;

    % Independent QAM frames and a matched pair of root-raised-cosine pulses.
    cfg.numSymbols    = 100;
    cfg.bitsPerSymbol = 4;
    cfg.symbolRateHz  = 1e4;
    cfg.rolloff       = 0.5;
    cfg.spanSymbols   = 16;
    cfg.sps           = 2;

    % One independent frame per Monte Carlo trial at each SNR.
    cfg.snrDb         = -30:5:30;
    cfg.numTrials     = 1000;
    cfg.toleranceDeg  = 5;
    cfg.seed          = 1;
end
