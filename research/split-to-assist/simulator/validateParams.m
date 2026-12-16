function validateParams(p)
%VALIDATEPARAMS Reject incompatible settings before expensive generation.
assert(p.L>0 && p.GuardFactor>1,'Padding requires L>0 and GuardFactor>1.');
assert(p.observationSide>0 && p.observationSide<=p.L,'Invalid observation side.');
assert(p.lambda_BS>0 && p.lambda_UE>0,'Densities must be positive.');
assert(all(isfinite(p.omega)) && all(p.omega>=0 & p.omega<=1),'omega outside[0,1].');
assert(numel(unique(p.omega))==numel(p.omega),'Duplicate splitting values.');
assert(all(ismember(p.precoders,{'MF','statistical'})),'Unknown precoder.');
assert(all(ismember(p.activities,{'upper','one','zero','marginal','lower'})),'Unknown activity.');
assert(numel(unique(p.activities))==numel(p.activities),'Duplicate activity choices.');
if isfield(p,'activity') && isfield(p.activity,'upperBound')
    assert(ismember(p.activity.upperBound,{'load_dependent','one','markov','workload','quiet_input','markov_envelope','markov_rates'}),...
        'Unknown activity.upperBound option.');
end
if isfield(p,'activity') && isfield(p.activity,'upperBound') && strcmp(p.activity.upperBound,'markov_rates')
    assert(isnumeric(p.traffic.meanFileBits) && isscalar(p.traffic.meanFileBits) && ...
        isreal(p.traffic.meanFileBits) && isfinite(p.traffic.meanFileBits) && ...
        p.traffic.meanFileBits>0,'BSAP:RequestRates','meanFileBits must be positive and finite.');
    assert(isnumeric(p.traffic.rho_d) && isscalar(p.traffic.rho_d) && ...
        isreal(p.traffic.rho_d) && isfinite(p.traffic.rho_d) && p.traffic.rho_d>=0,...
        'BSAP:RequestRates','rho_d must be nonnegative and finite.');
end
if isfield(p,'activity') && isfield(p.activity,'upperBound') && strcmp(p.activity.upperBound,'quiet_input')
    assert(isfield(p.traffic,'fileDistribution') && strcmp(p.traffic.fileDistribution,'exponential'), ...
        'BSAP:QuietFileDistribution','quiet_input requires traffic.fileDistribution=exponential.');
end
% The workload bound needs an explicit second file-size moment. Other modes
% remain compatible with older structs that do not contain this field.
hasFileSecondMoment=isfield(p.traffic,'fileSecondMomentBits2') && ...
    ~isempty(p.traffic.fileSecondMomentBits2);
usesWorkload=isfield(p,'activity') && isfield(p.activity,'upperBound') && ...
    strcmp(p.activity.upperBound,'workload');
if usesWorkload
    assert(hasFileSecondMoment,'BSAP:FileSecondMoment',...
        ['upperBound=workload requires traffic.fileSecondMomentBits2=E[F^2]. ' ...
        'For exponential files, set it to 2*traffic.meanFileBits^2.']);
end
if hasFileSecondMoment
    fileSecondMoment=p.traffic.fileSecondMomentBits2;
    assert(isnumeric(fileSecondMoment) && isreal(fileSecondMoment) && ...
        isscalar(fileSecondMoment) && isfinite(fileSecondMoment) && ...
        fileSecondMoment>0,'BSAP:FileSecondMoment',...
        'traffic.fileSecondMomentBits2 must be a positive finite scalar.');
    assert(isscalar(p.traffic.meanFileBits) && ...
        isfinite(p.traffic.meanFileBits) && p.traffic.meanFileBits>0,...
        'BSAP:FileSecondMoment','traffic.meanFileBits must be positive and finite.');
    assert(fileSecondMoment>=p.traffic.meanFileBits^2*(1-64*eps),...
        'BSAP:FileSecondMoment',...
        'E[F^2] must be at least traffic.meanFileBits^2.');
end
if isfield(p,'activity') && isfield(p.activity,'endpointPolicy')
    policy=p.activity.endpointPolicy;
    assert((ischar(policy) && isrow(policy)) || ...
        (isstring(policy) && isscalar(policy)),...
        'activity.endpointPolicy must be physical or uniform.');
    assert(any(strcmp(char(policy),{'physical','uniform'})),...
        'activity.endpointPolicy must be physical or uniform.');
end
if isfield(p,'geometry')
    assert(ismember(p.geometry.backend,{'icc2026','icc2026_portable','ppp'}),...
        'Unknown geometry backend.');
    assert(p.geometry.minISDFactor>=0 && p.geometry.edgeGapFactor>=0,...
        'Geometry separation and edge inset factors must be nonnegative.');
end
assert(ismember(p.channel.model,{'correlated','uncorrelated'}),'Unknown channel model.');
assert(p.channel.kappa>=0 && p.channel.kappa<=1,'Invalid kappa.');
assert(p.channel.nu>2,'Exterior formula requires path-loss exponent>2.');
assert(p.fp.stabilityMargin>0 && p.fp.stabilityMargin<1,'Invalid stability margin.');
assert(p.fp.damping>0 && p.fp.damping<=1,'Damping must be in(0,1].');
assert(p.fp.tolerance>0 && p.fp.maxIterations>=1,'Invalid fixed-point settings.');
assert(p.out.rhoMax>=0 && p.out.rhoMax<=1 && p.out.powerMaxW>=0,'Invalid exterior settings.');
assert(p.out.apFraction>=0,'Exterior AP fraction must be nonnegative.');
if ~isempty(p.out.channelPowerBound)
    assert(isscalar(p.out.channelPowerBound) && isfinite(p.out.channelPowerBound) && ...
        p.out.channelPowerBound>=p.bs.MH*p.bs.MV,...
        'Exterior c_H must bound the unnormalized BS channel power M_BS.');
end
assert(p.N_MC>=1 && p.nRealShadow>=1 && p.nRealUE>=1 && p.nRealBS>=1,'Counts must be positive.');
assert(p.bs.powerW>0 && p.ap.powerW>0,'Transmit powers must be positive.');
assert(~isempty(p.ap.meanPerEdge) && all(isfinite(p.ap.meanPerEdge)) && ...
    all(p.ap.meanPerEdge>=0),'AP mean counts must be finite and nonnegative.');
if ~isempty(p.ap.lambda), assert(isscalar(p.ap.lambda) && p.ap.lambda>=0,'AP lambda must be a nonnegative scalar.'); end
bsapAPMinDistance(p.ap); % Validate both optional spacing controls before generation
assert(all([p.bs.MH p.bs.MV p.ap.MH p.ap.MV]>=1),'Invalid array dimensions.');
assert(ismember(p.compute.precision,{'single','double'}),'Invalid precision.');
assert(p.compute.precoderBatchSize>=1 && p.compute.precoderBatchSize==round(p.compute.precoderBatchSize),...
    'Precoder batch size must be a positive integer.');
assert(p.compute.maxGainBatchMB>0,'Gain batch memory budget must be positive.');
assert(p.metrics.delta>0 && p.metrics.delta<1,'Invalid quantile.');
if isfield(p.metrics,'aggregateSINRWeighting')
    assert(ismember(p.metrics.aggregateSINRWeighting,{'perUE','perLink','fractions'}),...
        'aggregateSINRWeighting must be perUE, perLink, or fractions.');
end
if isfield(p.plot,'comparisonFigures') && p.plot.comparisonFigures
    assert(numel(p.plot.comparisonActivities)>=1 && numel(p.plot.comparisonActivities)<=4,...
        'The comparison figure requires one to four activity choices.');
    assert(all(ismember(p.plot.comparisonActivities,p.activities)),...
        'Every comparison activity must be present in the simulated activities.');
    assert(numel(p.plot.comparisonOmegas)==4,...
        'The SINR comparison requires four omega panel values.');
    % Plot-only subsets and reference calculations may use smaller omega grids;
    % plotResults checks exact availability when the comparison is requested.
end
for type={'BS','AP'}
    c=channelParameters(p,type{1});
    assert(isscalar(c.nu) && c.nu>2,'Each path-loss exponent must exceed two.');
    assert(c.sigmaSF>=0 && c.dCorr>=0 && c.kappa>=0 && c.kappa<=1,'Invalid per-type channel parameters.');
    if isfield(c,'csiErrorScaling') && ~isempty(c.csiErrorScaling)
        assert(ismember(lower(char(c.csiErrorScaling)),{'relative','absolute'}),...
            'csiErrorScaling must be relative or absolute.');
    end
    if ~isempty(c.pathGainFcn), assert(isa(c.pathGainFcn,'function_handle'),'Path gain must be a function handle.'); end
end
end
