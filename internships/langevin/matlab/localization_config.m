function cfg = localization_config(source)
%LOCALIZATION_CONFIG Parameters of the Institut Langevin experiments.
%   Use 'matlab' for the poster inputs or 'cst' for the independent export.
    if nargin == 0
        source = 'matlab';
    end
    source = validatestring(source, {'matlab','cst'});
    root = fileparts(fileparts(mfilename('fullpath')));
    cfg.file = fullfile(root, 'data', [source '-cuts.mat']);
    cfg.seed = 2024;
    cfg.azimuthDeg = 30;
    cfg.component = 'y';
    cfg.waveSpeedMps = 3e8;
    cfg.rangeM = 20e3;
    cfg.snrDb = 5;
    cfg.singleDeg = 50;
    cfg.singleGain = .1 + .3i;
    cfg.multipleDeg = [10 20 30];
    cfg.multipleGain = [.3+.2i .2+.5i .23+.08i];
    cfg.pilotCount = 25;
    cfg.targetDeg = 60;
    cfg.sweepRangeM = 1e3;
    cfg.snrGridDb = -15:5:25;
    cfg.rangeErrorM = -500:100:500;
    cfg.trials = 1000;
end
