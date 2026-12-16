function model = prepare(cfg)
%PREPARE Check identifiability and compute the pulse once for a study.
%   MODEL = esprit.prepare(CFG) is also useful for single-frame experiments.
%   The returned configuration orders sources by increasing arrival angle.

    defaults = esprit.config();
    if ~isstruct(cfg) || ~isscalar(cfg) || ...
            ~isequal(sort(fieldnames(cfg)), sort(fieldnames(defaults)))
        error('esprit:Config', 'Start with the fields returned by esprit.config().');
    end

    countFields = {'numSensors','numSymbols','spanSymbols','sps','numTrials'};
    for k = 1:numel(countFields)
        key = countFields{k};
        validateattributes(cfg.(key), {'double'}, ...
            {'scalar','integer','finite','positive'}, 'esprit.prepare', key);
    end
    validateattributes(cfg.anglesDeg, {'double'}, ...
        {'real','vector','nonempty','finite','>=',-90,'<=',90});
    validateattributes(cfg.spacingLambda, {'double'}, ...
        {'scalar','real','finite','positive','<=',0.5});
    validateattributes(cfg.carrierHz, {'double'}, {'real','scalar','positive','finite'});
    validateattributes(cfg.symbolRateHz, {'double'}, {'real','scalar','positive','finite'});
    validateattributes(cfg.bitsPerSymbol, {'double'}, {'scalar','real','integer'});
    validateattributes(cfg.rolloff, {'double'}, {'real','scalar','>=',0,'<=',1});
    validateattributes(cfg.snrDb, {'double'}, {'real','vector','nonempty','finite'});
    validateattributes(cfg.toleranceDeg, {'double'}, {'real','scalar','finite','>=',0});
    validateattributes(cfg.seed, {'double'}, {'integer','scalar','>=',0,'<',2^32});

    cfg.anglesDeg = sort(cfg.anglesDeg(:).');
    cfg.snrDb = cfg.snrDb(:).';
    L = numel(cfg.anglesDeg);
    if L >= cfg.numSensors || L > cfg.numSymbols
        error('esprit:SourceCount', ...
            'Require fewer sources than sensors and at least L snapshots.');
    end
    if any(diff(cfg.anglesDeg) == 0)
        error('esprit:DuplicateAngle', 'The source angles must be distinct.');
    end
    if cfg.spacingLambda == 0.5 && any(abs(cfg.anglesDeg) == 90)
        error('esprit:Endfire', 'At half-wavelength spacing the two endfires coincide.');
    end
    if ~ismember(cfg.bitsPerSymbol, [2, 4])
        error('esprit:Modulation', 'Choose 2 bits for QPSK or 4 for 16-QAM.');
    end
    if cfg.sps < 1 + cfg.rolloff || mod(cfg.sps * cfg.spanSymbols, 2) ~= 0
        error('esprit:Sampling', ...
            'Use sps >= 1 + rolloff and an even product sps * spanSymbols.');
    end

    model.cfg = cfg;
    model.numSources = L;
    model.wavelengthM = 3e8 / cfg.carrierHz;  % Same propagation speed as the lab
    model.spacingM = cfg.spacingLambda * model.wavelengthM;
    model.sampleRateHz = cfg.sps * cfg.symbolRateHz;
    model.pulse = esprit.chain.raised_cosine(cfg.rolloff, cfg.spanSymbols, ...
                                             cfg.sps, 'sqrt');
end
