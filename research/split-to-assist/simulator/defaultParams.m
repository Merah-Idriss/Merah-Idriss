function p = defaultParams(profile)
%DEFAULTPARAMS Editable starting values, not a calibrated 2027 scenario.
% All densities m^-2 (AP density m^-1), powers W, bandwidth Hz, sizes bits.
if nargin == 0, profile = 'demo'; end
p.profile = lower(char(profile));
p.seed = 34;
p.L = 1600;                       % Original inner networkGen square side
p.GuardFactor = 1.5;              % Original padded/inner side ratio
p.observationSide = 1000;         % CDF observation only; no new padding
p.requireFullObservation = false; % Set true to require full BS coverage of observation square
p.ISD = 400;                     % Compatibility with original networkGen
p.geometry.backend = 'icc2026_portable'; % Half-plane clipping on the padded layout
p.geometry.minISDFactor = 0.6;   % Original minimum separation = 0.6*ISD
p.geometry.edgeGapFactor = 0.7;  % Original padded-edge inset = 0.7*d_min
p.lambda_BS = 4.93e-6;
p.lambda_UE = 30e-6;
p.h_BS = 50; p.h_AP = 10; p.h_UT = 1.5;
p.nRealBS = 1;
p.nRealUE = 2;
p.nRealShadow = 3;                % SAME UE locations, different shadow fields
p.N_MC = 24;
p.minPointsPerCell = 4;           % Load quadrature only; never added to CDF population
p.covGridSpacing = 150;
p.omega = linspace(0,1,20);
p.precoders = {'MF','statistical'}; % Either name, or both
p.activities = {'upper','zero','marginal','lower'};
p.activity.upperBound = 'load_dependent'; % Also: one, markov, workload, quiet_input, markov_envelope, markov_rates
p.activity.endpointPolicy = 'physical'; % 'physical' or 'uniform'
% physical: zero-fraction streams are absent at omega=0/1 (legacy behavior).
% uniform: constant-one, markov_envelope and markov_rates retain interior interference
% beams at omega=0/1. Queue loads and metrics still use the actual fractions.
% load_dependent: min(1,Theta_interferer/Theta_serving), rigorous for BUSY
% conditioning; used as a class-independent closure for UE-specific service.
% one: pointwise worst-case conditional activity a=1.
% markov: min(1,q/r,q*(1+r+q)/(r+q+r*q)), r=serving, q=interfering load.
% Requires the independent Markov-completion approximation and the same
% busy-to-class closure; it is not a pointwise bound for common parent sizes.
% workload: shared-input workload upper bound; uses link capacities and
% fractions as well as loads, and requires traffic.fileSecondMomentBits2.
% markov_rates: ON/OFF upper envelope using the actual partner/serving request
% rate ratio. Request rates are computed automatically from represented areas
% and positive file fractions; no additional parameter or file-law assumption.
p.BW = 90e6; p.f_c = 3.5e9;
p.noise_dBm = -94.46;
p.rateEfficiency = 1;            % C=W E log2(1+SINR), no hidden ICC factor0.7
p.bs.MH = 4; p.bs.MV = 4;
p.bs.powerW = 18;
p.ap.MH = 2; p.ap.MV = 2;
p.ap.powerW = 4;
p.ap.rAdmission = 120;           % Provisional [m]
p.ap.minDistanceFactor = 0.75;  % Global AP spacing / rAdmission; 0 disables thinning
p.ap.minDistance = [];          % Optional spacing [m], overrides the factor (0 disables)
p.ap.meanPerEdge = [2 3];        % Candidate PPP means before spacing; not exact counts
p.ap.lambda = [];               % Optional fixed intensity [AP/m], overrides mean/edge
p.ap.referenceMeanEdgeLength = []; % Driver uses2/(3*sqrt(lambda_BS)) if omitted
p.traffic.meanFileBits = 20e6;
p.traffic.fileDistribution = 'exponential'; % Required by quiet_input closed form
p.traffic.fileSecondMomentBits2 = []; % Explicit E[F^2] for upperBound='workload'
p.traffic.filesPerUEPerSecond = 0.1;
p.traffic.rho_d = p.lambda_UE*p.traffic.filesPerUEPerSecond*...
    p.traffic.meanFileBits;      % 60 bit/s/m^2 (60 Mbit/s/km^2)
p.channel.model = 'correlated'; % 'correlated' or 'uncorrelated' diffuse component
p.channel.nu = 3.52;
p.channel.refLossDB = -32.5-20*log10(p.f_c/1e9);
p.channel.KmuDB = 9; p.channel.KsigmaDB = 5;
p.channel.Lrays = 34;
p.channel.pas = 'laplacian';
p.channel.azSpreadDeg = 20;      % Provisional fixed RMS spreads
p.channel.elSpreadDeg = 5;
p.channel.rayWeights = 'equal';
p.channel.pathGainFcn = [];       % Optional @(d3,d2,fc,hTX,hUE), linear power gain
p.channel.useLOSProbability = false;
p.channel.kappa = 0;            % 0 means perfect CSI; inspect csiErrorScaling for nonzero values
p.channel.csiErrorScaling = 'absolute'; % Set relative for errors scaled by the link gain
p.channel.sigmaSF = 4;
p.channel.dCorr = 10;
p.channel.nShadowModes = 128;
p.bs.channel = struct('nu',3.52,'refLossDB',p.channel.refLossDB,'pathGainFcn',[]);
p.ap.channel = struct('nu',2.8,'refLossDB',p.channel.refLossDB,'pathGainFcn',[]);
% AP exponent is provisional. Any per-type channel field overrides the
% common setting; missing/empty fields inherit it. Both path laws are editable.
p.statistical.activityWeights = 'equilibrium'; % Or 'reference' to freeze Q weights
p.statistical.referenceLoad = 0.5;
p.statistical.relativeRidge = 1e-9; % Numerical conditioning, reported in README
p.fp.initialLoad = 0.2;
p.fp.tolerance = 1e-4;
p.fp.maxIterations = 500;
p.fp.stabilityMargin = 1e-4;
p.fp.damping = 0.6;
p.out.method = 'closed_form_bound'; % Supplied appendix: Gamma_out*lambda_BS*Upsilon*J_n(d)
p.out.rhoMax = 1;               % rho_out^max, set before running the study
p.out.powerMaxW = p.bs.powerW;  % P_tx^max [W], set before running the study
p.out.apFraction = 0.1;         % Set0 to omit exterior AP interference
p.out.channelPowerBound = [];  % c_H: [] uses actual BS antenna count; c_W=1
p.out.customFcn = [];           % @(net,ue,p) column of total exterior powers [W]
p.out.quadratureSpacing = 40;   % For finite-ring option
p.metrics.delta = 0.05;
p.metrics.sinrThresholdDB = -4;
p.metrics.sinrGridDB = linspace(-30,50,401);
p.metrics.rateGridMbps = unique([0 logspace(-4,3.5,600)]);
p.metrics.storeRawRates = true;
p.metrics.aggregateSINRWeighting = 'perUE'; % Pool positive BS/AP links; equal UE mass
p.compute.parallel = false;    % One parfor over (BS,UE) jobs; no nested parfor
p.compute.precision = 'single';
p.compute.scenarioBatchSize = 8;
p.compute.precoderBatchSize = 4;  % Statistical load-state pages per solve
p.compute.maxGainBatchMB = 256;   % Gain-tensor budget per worker (other arrays extra)
p.compute.usePageFunctions = true;
p.compute.verbose = true;
p.save.directory = fullfile(pwd,'results');
p.save.checkpoints = true;
p.plot.omegaIndices = [1 10 20]; % Any indices, including1:20
p.plot.precoders = p.precoders;
p.plot.activities = p.activities;
p.plot.rateMetrics = {'harmonicLower','tightLower','weightedDiagnostic','tightUpper'};
% Select any subset/order: harmonicLower, tightLower, tightUpper, weightedDiagnostic, sumUpper.
p.plot.sinrLink = 'BS';        % 'BS','AP','assistedBS'
p.plot.comparisonFigures = true;
p.plot.legacyFigures = false; % Set true to retain the separate legacy figures too
p.plot.comparisonActivities = p.activities;
p.plot.comparisonOmegas = [0 1 0.5 0.25]; % Exact values, not nearest-grid replacements
p.plot.rateComparisonKind = 'quantile'; % 'quantile' versus omega, or 'cdf'
p.plot.rateCDFOmega = 0.5;
p.plot.fontName = 'Times New Roman';
p.plot.fontSize = 11;
p.plot.interpreter = 'latex';
p.plot.saveFigures = true;   % PNG and vector PDF under results/figures
p.plot.showObservation = true;
p.plot.showLinks = false;
p.plot.maxLinkUEs = 40;
p.plot.annotateLoads = false;
switch p.profile
    case 'demo'
        % Small enough to check the workflow before increasing sample counts.
    case 'research'
        p.nRealBS = 10; p.nRealUE = 100; p.nRealShadow = 20; p.N_MC = 1000;
        p.bs.MV = 16; p.bs.MH = 4; p.covGridSpacing = 100;
        p.compute.parallel = true;
    case 'smoke'
        p.nRealBS = 1; p.nRealUE = 1; p.nRealShadow = 2; p.N_MC = 4;
        p.bs.MH = 2; p.bs.MV = 2; p.ap.MH = 1; p.ap.MV = 2;
        p.covGridSpacing = 400; p.minPointsPerCell = 2;
        p.channel.Lrays = 6; p.fp.tolerance = 1e-3;
        p.fp.maxIterations = 150; p.ap.meanPerEdge = 2;
        p.compute.precision = 'double'; p.compute.verbose = false;
        p.save.checkpoints = false;
    otherwise
        error('BSAP:Profile','Unknown profile %s.',p.profile);
end
end
