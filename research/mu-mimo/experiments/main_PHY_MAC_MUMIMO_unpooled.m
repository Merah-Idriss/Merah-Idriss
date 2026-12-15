% main_PHY_MAC_MUMIMO_unpooled.m
% Sweep the orthogonality threshold for a single array and traffic density.
% Run from the project root after setup_project. See README.md for inputs and units.

%% Project paths and output
projectRoot = fileparts(fileparts(mfilename('fullpath')));
addpath(projectRoot);
setup_project;
outDir = fullfile(projectRoot,'results','eps');
if ~exist(outDir,'dir'), mkdir(outDir); end
saveResults = true;              % Write the summary and plotting matrices.
saveFullModels = false;          % Also include large intermediate objects in the MAT file.
params = struct();
rng(1);

%% ---------------------- Parameters ----------------------

% Geometry / traffic
params.lambda_BS = 4.93*1e-6;
ISD = 1/sqrt(params.lambda_BS);
area_side =1000;
params.L = area_side;

params.rho_d = 200e6/1e6;          % traffic density proxy
params.mu_d = 15e6;                % mean file size [bits]
params.lambda_flow_per_UE = 0.1;   % [flows/s/UE]

params.lambda_UE = params.rho_d/(params.mu_d*params.lambda_flow_per_UE);
params.lambda_d = params.lambda_flow_per_UE * params.lambda_UE;

% PHY
params.BW = 90e6;
params.M_H = 4;
params.M_V = 4;
params.N_Tx = params.M_H * params.M_V;

params.f_c = 3.5e9;
params.P_Tx = 20;

params.noise_dBm = -174 + 10*log10(params.BW);

params.h_UT = 1.5;
params.h_BS = 50;
params.sigma_SF = 4;
params.beta = 2.9;
params.scenario = 'umi';
params.G_dBi = 0;

c = 3e8;
lambda_c = c / params.f_c;
params.d_H = 0.5 * lambda_c;
params.d_V = 0.5 * lambda_c;

% NLoS only
params.nlos_mode = 'finite-ray';
params.pas_dist = 'laplacian';
params.L_rays = 50;
params.ray_weights_mode = 'pdf';
params.dcorr = 10;

% Legacy / ignored in NLoS-only use
params.K_mu_dB = -2;
params.K_sigma_dB = -2;

% Monte Carlo
params.N_real = 40;
params.N_MC = 400;

% Queue / fixed-point
params.max_iter = 200;
params.tol = 1e-3;
params.n_max = 30;                 % queue-state truncation / tail index
params.m_max = 12;                 % max MU rank
params.S_sched = params.m_max;     % scheduling cap
params.fp_relax = 0.95;
params.Theta_init = [];
params.min_service_rate = 1e-12;
params.verbose_fp = false;

% Hazard PMF calibration
params.N_hazardCal = 600;
params.N_candHaz = 64;
params.hazardCalBlock = 64;
params.rank_proxy_mode = 'hazard';

% Instantaneous page-wise PHY grouping
params.N_group_pages = params.N_MC;   % set smaller for speed, = N_MC for fullest MC
params.avgInterfererSeeds = false;    % true = average all seeds, false = one realized seed/page

% Angular spreads
params.ASA_deg_nlos = 55;
params.ZSA_deg_nlos = 8;


params.use_campbell_outside = true;
params.target_percentile = 95;
params.theta_dB_th = -6.7;
% Visualization / metrics
params.do_visualize = true;

% Compatibility
params.compute_initial_Cbar = false;
params.useParforInside = exist('gcp','file') == 2 && license('test','Distrib_Computing_Toolbox');

% Old generator compatibility
params.trace_realizations = 1:params.N_real;
params.N_fast = 20;
params.N_pair = 1;

%% ---------------------- Power consumption model ----------------------
% Units:
%   P_off, P0, P_ant, P_Tx/eta_PA are in Watts.
%   c_MRT is interpreted here as W per antenna-stream equivalent.
%
% P_on,x = P0 + M*P_ant + P_Tx/eta_PA + c_MRT*M*i_bar_x
% P_avg,x = (1-Theta_bar_x)*P_off + Theta_bar_x*P_on,x

params.P_off  = 48;      % [W] sleep/idle-mode power
params.P0     = 78;     % [W] load-independent active power
params.P_ant  = 1.0;     % [W/antenna] per-antenna circuit/baseband power
params.eta_PA = 0.39;    % PA efficiency
params.c_MRT  = 0.10;    % [W/(antenna*scheduled UE)] MRT processing coefficient

%% ---------------------- Epsilon sweep ----------------------

epsilon_vec = [0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 0.98];
% epsilon_vec = 0.2;

N_eps = numel(epsilon_vec);

%% ---------------------- Open parallel pool ----------------------

if params.useParforInside
    p = gcp('nocreate');
    if isempty(p), p = parpool('local'); end
    fprintf('Parallel pool active with %d workers.\n\n', p.NumWorkers);
end

count = 0;
N_BS_desired = 7;

%% ---------------------- Network generation ----------------------

attempts = 0;
while count == 0
    % Conditioning on a specific site count must not loop indefinitely.
    attempts = attempts + 1;
    if attempts > 500
        error('MUMIMO:Layout','No matching layout after 500 draws. Check site counts.');
    end

    try
        [UE_locs_all, Vinner, BS_locs, BS_all, Vexp, idx_inner, AreaUnion] = networkGen( ...
            params.lambda_BS, params.lambda_UE, params.L, params.N_real, ...
            params.h_UT, params.h_BS, ISD, ...
            'GuardFactor', 1.5, ...
            'SampleUEOnPadded', true, ...
            'ReturnOnlyUEInsideUnion', true);
    catch err
        if strcmp(err.identifier,'MUMIMO:EmptyWindow'), continue; end
        rethrow(err);
    end

    if size(BS_locs,2) == N_BS_desired && size(BS_all,2) <=13 && size(BS_all,2) >=11
        count = 1;
    end

end

S_inner = AreaUnion;

fprintf('Generated network:\n');
fprintf(' Inner BS count : %d\n', size(BS_locs,2));
fprintf(' Total BS count : %d\n', size(BS_all,2));
fprintf(' Union area : %.2f m^2\n', S_inner);
fprintf(' UE density : %.4e /m^2\n', params.lambda_UE);
fprintf(' Flow density : %.4e /s/m^2\n', params.lambda_d);
fprintf(' m_max / n_max : %d / %d\n', params.m_max, params.n_max);
fprintf(' ASA/ZSA [deg] : %.1f / %.1f\n', params.ASA_deg_nlos, params.ZSA_deg_nlos);
fprintf('\n');

%% ---------------------- Allocate sweep outputs ----------------------

rankModelSweep = cell(N_eps,1);
rateModelSweep = cell(N_eps,1);
fpRealModelSweep = cell(N_eps,1);
targetsSweep = cell(N_eps,1);

meanTp_Mbps = nan(N_eps,1);
pctlTp_Mbps = nan(N_eps,1);
meanTpStable_Mbps = nan(N_eps,1);
pctlTpStable_Mbps = nan(N_eps,1);

meanTheta = nan(N_eps,1);
meanEN_finite = nan(N_eps,1);
meanCellAvgTp_Mbps = nan(N_eps,1);
meanLittleStable_Mbps = nan(N_eps,1);

stableFrac = nan(N_eps,1);
stableRealFrac = nan(N_eps,1);
stableAreaFrac = nan(N_eps,1);

meanEIprobe = nan(N_eps,1);

% Coverage summaries: original / active-cell / typical-present-user
meanCoverage = nan(N_eps,1);
meanCoverageStable = nan(N_eps,1);

meanCoverageActive = nan(N_eps,1);
meanCoverageActiveStable = nan(N_eps,1);

meanCoverageUser = nan(N_eps,1);
meanCoverageUserStable = nan(N_eps,1);

% Effective-throughput summaries using original coverage
meanREff_Mbps = nan(N_eps,1);
pctlREff_Mbps = nan(N_eps,1);
meanREffStable_Mbps = nan(N_eps,1);
pctlREffStable_Mbps = nan(N_eps,1);
sumREff_Mbps = nan(N_eps,1);
sumREffStable_Mbps = nan(N_eps,1);

rawSumREff_Mbps = nan(N_eps,1);
rawSumREffStable_Mbps = nan(N_eps,1);
densityREff_Mbpskm2 = nan(N_eps,1);
densityREffStable_Mbpskm2 = nan(N_eps,1);

% Effective-throughput summaries using active-cell coverage
meanREffActive_Mbps = nan(N_eps,1);
pctlREffActive_Mbps = nan(N_eps,1);
meanREffActiveStable_Mbps = nan(N_eps,1);
pctlREffActiveStable_Mbps = nan(N_eps,1);
sumREffActive_Mbps = nan(N_eps,1);
sumREffActiveStable_Mbps = nan(N_eps,1);

rawSumREffActive_Mbps = nan(N_eps,1);
rawSumREffActiveStable_Mbps = nan(N_eps,1);
densityREffActive_Mbpskm2 = nan(N_eps,1);
densityREffActiveStable_Mbpskm2 = nan(N_eps,1);

% Effective-throughput summaries using typical-present-user coverage
meanREffUser_Mbps = nan(N_eps,1);
pctlREffUser_Mbps = nan(N_eps,1);
meanREffUserStable_Mbps = nan(N_eps,1);
pctlREffUserStable_Mbps = nan(N_eps,1);
sumREffUser_Mbps = nan(N_eps,1);
sumREffUserStable_Mbps = nan(N_eps,1);

rawSumREffUser_Mbps = nan(N_eps,1);
rawSumREffUserStable_Mbps = nan(N_eps,1);
densityREffUser_Mbpskm2 = nan(N_eps,1);
densityREffUserStable_Mbpskm2 = nan(N_eps,1);

%% ---------------------- Power / EE summaries ----------------------

powerModelSweep = cell(N_eps,1);

meanThetaPower = nan(N_eps,1);
meanIbar = nan(N_eps,1);

meanPavg_W = nan(N_eps,1);
sumPavg_W = nan(N_eps,1);
sumPavgStable_W = nan(N_eps,1);

sumPon_W = nan(N_eps,1);
meanPon_W = nan(N_eps,1);

EE_original_MbitJ = nan(N_eps,1);
EE_original_stable_MbitJ = nan(N_eps,1);

EE_active_MbitJ = nan(N_eps,1);
EE_active_stable_MbitJ = nan(N_eps,1);

EE_user_MbitJ = nan(N_eps,1);
EE_user_stable_MbitJ = nan(N_eps,1);

%% ---------------------- Sweep loop ----------------------

for k = 1:N_eps

    params.eps_greedy = epsilon_vec(k);

    fprintf('============================================================\n');
    fprintf('Sweep %d / %d : epsilon = %.4f (epsilon^2 = %.4f)\n', ...
        k, N_eps, epsilon_vec(k), epsilon_vec(k)^2);
    fprintf('============================================================\n');

    %% Step 1: PMF

    fprintf('Step 1/5: Building MU-rank PMF (hazard, remaining set)...\n');

    tic;
    rankModel = BuildRankPMF(BS_locs, Vinner, params);
    t1 = toc;

    rankModelSweep{k} = rankModel;

    nProbe = min(4,params.n_max);

    if isfield(rankModel,'E_I_corr') && ~isempty(rankModel.E_I_corr)
        meanEIprobe(k) = mean(rankModel.E_I_corr(:, nProbe), 'omitnan');
    else
        meanEIprobe(k) = NaN;
    end

    fprintf(' Done in %.2f s\n', t1);

    if isfield(rankModel,'proxy_name')
        fprintf(' Proxy type : %s\n', rankModel.proxy_name);
    end

    fprintf(' Mean E[I|N=%d] hazard : %.4f\n', ...
        nProbe, meanEIprobe(k));
    fprintf('\n');

    %% Step 2: Per-real PHY state rates precomputation

    fprintf('Step 2/5: Precomputing state-dependent PHY rates per realization...\n');

    tic;
    rateModel = ComputeStateRatesPerReal(BS_locs, UE_locs_all, Vinner, Vexp, rankModel, params, S_inner);
    t2 = toc;

    fprintf(' Done in %.2f s\n', t2);

    if isfield(rateModel,'Cbar_n_init_mean_over_real') && ~isempty(rateModel.Cbar_n_init_mean_over_real)
        fprintf(' Initial mean Cbar_n(:,1) over realizations: %.4f Mbps\n', ...
            mean(rateModel.Cbar_n_init_mean_over_real(:,1), 'omitnan') / 1e6);
    else
        fprintf(' Initial Cbar_n skipped (compute_initial_Cbar = false)\n');
    end

    fprintf('\n');

    %% Step 3: One fixed point per realization

    fprintf('Step 3/5: Solving activity fixed point per realization...\n');

    tic;
    fpRealModel = SolveActivityFixedPointPerReal(rateModel, BS_locs, Vinner, params);
    t3 = toc;

    fpRealModelSweep{k} = fpRealModel;

    fprintf(' Done in %.2f s\n', t3);
    fprintf(' Converged realizations : %d / %d\n', ...
        sum(fpRealModel.converged_real), params.N_real);
    fprintf(' Mean iterations : %.2f\n', ...
        mean(fpRealModel.iter_count_real, 'omitnan'));
    fprintf(' Fully stable realizations : %d / %d\n', ...
        sum(all(fpRealModel.stableCell_real,1)), params.N_real);
    fprintf(' Mean Theta_bar over BSs and realizations : %.4f\n', ...
        mean(fpRealModel.Theta_real(:), 'omitnan'));

    finiteEN = fpRealModel.E_n_real(isfinite(fpRealModel.E_n_real));

    if isempty(finiteEN)
        fprintf(' Mean finite E[N] : NaN/Inf\n');
    else
        fprintf(' Mean finite E[N] : %.4f\n', mean(finiteEN));
    end

    fprintf('\n');

    %% Step 4: Finalize rates / exact per-rank coverage per realization

    fprintf('Step 4/5: Finalizing rates per realization...\n');

    tic;
    rateModel = FinalizeRatesPerReal(rateModel, fpRealModel, params);
    t4 = toc;

    rateModelSweep{k} = rateModel;

    fprintf(' Done in %.2f s\n', t4);

    if isfield(rateModel, 'Cbar_n_mean_over_real') && ~isempty(rateModel.Cbar_n_mean_over_real)
        fprintf(' Final mean Cbar_n(:,1) over realizations: %.4f Mbps\n', ...
            mean(rateModel.Cbar_n_mean_over_real(:,1), 'omitnan') / 1e6);
    end

    fprintf('\n');

    %% Step 5: Throughput / exact coverage post-processing

    fprintf('Step 5/5: Post-processing throughput and exact coverage per realization...\n');

    tic;
    targets = PostProcessThroughputPerReal(BS_locs, Vinner, rateModel, fpRealModel, params, S_inner);
    t5 = toc;

    targetsSweep{k} = targets;

    fprintf(' Done in %.2f s\n', t5);

    %% Step 6: Power consumption / energy efficiency

    powerModel = ComputePowerConsumptionMRT(rateModel, fpRealModel, params);
    powerModelSweep{k} = powerModel;



    fprintf('Results:\n');

    fprintf(' Mean throughput (overall) : %.4f Mbps\n', targets.mean_throughput / 1e6);
    fprintf(' Mean throughput (stable only) : %.4f Mbps\n', targets.mean_throughput_stable_only / 1e6);
    fprintf(' %.1f%% exceedance throughput (overall) : %.4f Mbps\n', ...
        params.target_percentile, targets.percentile_throughput / 1e6);
    fprintf(' %.1f%% exceedance throughput (stable only) : %.4f Mbps\n', ...
        params.target_percentile, targets.percentile_throughput_stable_only / 1e6);

    fprintf('\nCoverage metrics:\n');
    fprintf(' Original coverage (overall) : %.4f\n', targets.coverage);
    fprintf(' Original coverage (stable only) : %.4f\n', targets.coverage_stable_only);

    fprintf(' Active-cell coverage (overall) : %.4f\n', targets.coverage_active);
    fprintf(' Active-cell coverage (stable only) : %.4f\n', targets.coverage_active_stable_only);

    fprintf(' Typical-present-user coverage (overall) : %.4f\n', targets.coverage_user);
    fprintf(' Typical-present-user coverage (stable only) : %.4f\n', targets.coverage_user_stable_only);

    fprintf('\nEffective throughput using original coverage:\n');
    fprintf(' Mean R_eff (overall) : %.4f Mbps\n', targets.mean_R_eff / 1e6);
    fprintf(' Mean R_eff (stable only) : %.4f Mbps\n', targets.mean_R_eff_stable_only / 1e6);
    fprintf(' %.1f%% exceedance R_eff (overall) : %.4f Mbps\n', ...
        params.target_percentile, targets.percentile_R_eff / 1e6);
    fprintf(' %.1f%% exceedance R_eff (stable only) : %.4f Mbps\n', ...
        params.target_percentile, targets.percentile_R_eff_stable_only / 1e6);
    fprintf(' Area-weighted mean R_eff (overall) : %.4f Mbps\n', targets.sum_R_eff_density);
    fprintf(' Area-weighted mean R_eff (stable only) : %.4f Mbps\n', targets.sum_R_eff_stable_only_density);
    fprintf(' Raw cell-sum R_eff (overall) : %.4f Mbps\n', targets.raw_sum_R_eff / 1e6);
    fprintf(' Raw cell-sum R_eff (stable only) : %.4f Mbps\n', targets.raw_sum_R_eff_stable_only / 1e6);
    fprintf(' R_eff density (overall) : %.4f Mbps/km^2\n', targets.density_R_eff_Mbpskm2);
    fprintf(' R_eff density (stable only) : %.4f Mbps/km^2\n', targets.density_R_eff_stable_only_Mbpskm2);

    fprintf('\nEffective throughput using active-cell coverage:\n');
    fprintf(' Mean R_eff_active (overall) : %.4f Mbps\n', targets.mean_R_eff_active / 1e6);
    fprintf(' Mean R_eff_active (stable only) : %.4f Mbps\n', targets.mean_R_eff_active_stable_only / 1e6);
    fprintf(' %.1f%% exceedance R_eff_active (overall) : %.4f Mbps\n', ...
        params.target_percentile, targets.percentile_R_eff_active / 1e6);
    fprintf(' %.1f%% exceedance R_eff_active (stable only) : %.4f Mbps\n', ...
        params.target_percentile, targets.percentile_R_eff_active_stable_only / 1e6);
    fprintf(' Area-weighted mean R_eff_active (overall) : %.4f Mbps\n', targets.sum_R_eff_active_density);
    fprintf(' Area-weighted mean R_eff_active (stable only) : %.4f Mbps\n', targets.sum_R_eff_active_stable_only_density);
    fprintf(' Raw cell-sum R_eff_active (overall) : %.4f Mbps\n', targets.raw_sum_R_eff_active / 1e6);
    fprintf(' Raw cell-sum R_eff_active (stable only) : %.4f Mbps\n', targets.raw_sum_R_eff_active_stable_only / 1e6);
    fprintf(' R_eff_active density (overall) : %.4f Mbps/km^2\n', targets.density_R_eff_active_Mbpskm2);
    fprintf(' R_eff_active density (stable only) : %.4f Mbps/km^2\n', targets.density_R_eff_active_stable_only_Mbpskm2);

    fprintf('\nEffective throughput using typical-present-user coverage:\n');
    fprintf(' Mean R_eff_user (overall) : %.4f Mbps\n', targets.mean_R_eff_user / 1e6);
    fprintf(' Mean R_eff_user (stable only) : %.4f Mbps\n', targets.mean_R_eff_user_stable_only / 1e6);
    fprintf(' %.1f%% exceedance R_eff_user (overall) : %.4f Mbps\n', ...
        params.target_percentile, targets.percentile_R_eff_user / 1e6);
    fprintf(' %.1f%% exceedance R_eff_user (stable only) : %.4f Mbps\n', ...
        params.target_percentile, targets.percentile_R_eff_user_stable_only / 1e6);
    fprintf(' Area-weighted mean R_eff_user (overall) : %.4f Mbps\n', targets.sum_R_eff_user_density);
    fprintf(' Area-weighted mean R_eff_user (stable only) : %.4f Mbps\n', targets.sum_R_eff_user_stable_only_density);
    fprintf(' Raw cell-sum R_eff_user (overall) : %.4f Mbps\n', targets.raw_sum_R_eff_user / 1e6);
    fprintf(' Raw cell-sum R_eff_user (stable only) : %.4f Mbps\n', targets.raw_sum_R_eff_user_stable_only / 1e6);
    fprintf(' R_eff_user density (overall) : %.4f Mbps/km^2\n', targets.density_R_eff_user_Mbpskm2);
    fprintf(' R_eff_user density (stable only) : %.4f Mbps/km^2\n', targets.density_R_eff_user_stable_only_Mbpskm2);

    fprintf('\n');


    fprintf('\nPower consumption model:\n');
    fprintf(' Mean scheduled MU rank i_bar : %.4f\n', powerModel.mean_i_bar);
    fprintf(' Mean activity used for power : %.4f\n', powerModel.mean_Theta);
    fprintf(' Mean P_on per BS : %.4f W\n', powerModel.mean_P_on_W);
    fprintf(' Mean P_avg per BS : %.4f W\n', powerModel.mean_P_avg_W);
    fprintf(' Sum P_avg network : %.4f W\n', powerModel.sum_P_avg_W);
    fprintf(' Sum P_avg stable-only : %.4f W\n', powerModel.sum_P_avg_stable_only_W);

    fprintf('\nEnergy efficiency:\n');
    fprintf(' EE original coverage : %.4f Mbit/J\n', targets.raw_sum_R_eff / max(powerModel.sum_P_avg_W, eps) / 1e6);
    fprintf(' EE original coverage, stable only : %.4f Mbit/J\n', targets.raw_sum_R_eff_stable_only / max(powerModel.sum_P_avg_stable_only_W, eps) / 1e6);

    fprintf(' EE active-cell coverage : %.4f Mbit/J\n', targets.raw_sum_R_eff_active / max(powerModel.sum_P_avg_W, eps) / 1e6);
    fprintf(' EE active-cell coverage, stable only : %.4f Mbit/J\n', targets.raw_sum_R_eff_active_stable_only / max(powerModel.sum_P_avg_stable_only_W, eps) / 1e6);

    fprintf(' EE present-user coverage : %.4f Mbit/J\n', targets.raw_sum_R_eff_user / max(powerModel.sum_P_avg_W, eps) / 1e6);
    fprintf(' EE present-user coverage, stable only : %.4f Mbit/J\n', targets.raw_sum_R_eff_user_stable_only / max(powerModel.sum_P_avg_stable_only_W, eps) / 1e6);

    fprintf('\n');

    meanThetaPower(k) = powerModel.mean_Theta;
    meanIbar(k) = powerModel.mean_i_bar;

    meanPavg_W(k) = powerModel.mean_P_avg_W;
    sumPavg_W(k) = powerModel.sum_P_avg_W;
    sumPavgStable_W(k) = powerModel.sum_P_avg_stable_only_W;

    sumPon_W(k) = powerModel.sum_P_on_W;
    meanPon_W(k) = powerModel.mean_P_on_W;

    EE_original_MbitJ(k) = targets.raw_sum_R_eff / max(powerModel.sum_P_avg_W, eps) / 1e6;
    EE_original_stable_MbitJ(k) = targets.raw_sum_R_eff_stable_only / max(powerModel.sum_P_avg_stable_only_W, eps) / 1e6;

    EE_active_MbitJ(k) = targets.raw_sum_R_eff_active / max(powerModel.sum_P_avg_W, eps) / 1e6;
    EE_active_stable_MbitJ(k) = targets.raw_sum_R_eff_active_stable_only / max(powerModel.sum_P_avg_stable_only_W, eps) / 1e6;

    EE_user_MbitJ(k) = targets.raw_sum_R_eff_user / max(powerModel.sum_P_avg_W, eps) / 1e6;
    EE_user_stable_MbitJ(k) = targets.raw_sum_R_eff_user_stable_only / max(powerModel.sum_P_avg_stable_only_W, eps) / 1e6;

    %% Scalar summaries

    meanTp_Mbps(k) = targets.mean_throughput / 1e6;
    pctlTp_Mbps(k) = targets.percentile_throughput / 1e6;
    meanTpStable_Mbps(k) = targets.mean_throughput_stable_only / 1e6;
    pctlTpStable_Mbps(k) = targets.percentile_throughput_stable_only / 1e6;

    meanCoverage(k) = targets.coverage;
    meanCoverageStable(k) = targets.coverage_stable_only;

    meanCoverageActive(k) = targets.coverage_active;
    meanCoverageActiveStable(k) = targets.coverage_active_stable_only;

    meanCoverageUser(k) = targets.coverage_user;
    meanCoverageUserStable(k) = targets.coverage_user_stable_only;

    meanREff_Mbps(k) = targets.mean_R_eff / 1e6;
    pctlREff_Mbps(k) = targets.percentile_R_eff / 1e6;
    meanREffStable_Mbps(k) = targets.mean_R_eff_stable_only / 1e6;
    pctlREffStable_Mbps(k) = targets.percentile_R_eff_stable_only / 1e6;
    sumREff_Mbps(k) = targets.sum_R_eff_density;
    sumREffStable_Mbps(k) = targets.sum_R_eff_stable_only_density;
    rawSumREff_Mbps(k) = targets.raw_sum_R_eff / 1e6;
    rawSumREffStable_Mbps(k) = targets.raw_sum_R_eff_stable_only / 1e6;
    densityREff_Mbpskm2(k) = targets.density_R_eff_Mbpskm2;
    densityREffStable_Mbpskm2(k) = targets.density_R_eff_stable_only_Mbpskm2;

    meanREffActive_Mbps(k) = targets.mean_R_eff_active / 1e6;
    pctlREffActive_Mbps(k) = targets.percentile_R_eff_active / 1e6;
    meanREffActiveStable_Mbps(k) = targets.mean_R_eff_active_stable_only / 1e6;
    pctlREffActiveStable_Mbps(k) = targets.percentile_R_eff_active_stable_only / 1e6;
    sumREffActive_Mbps(k) = targets.sum_R_eff_active_density;
    sumREffActiveStable_Mbps(k) = targets.sum_R_eff_active_stable_only_density;
    rawSumREffActive_Mbps(k) = targets.raw_sum_R_eff_active / 1e6;
    rawSumREffActiveStable_Mbps(k) = targets.raw_sum_R_eff_active_stable_only / 1e6;
    densityREffActive_Mbpskm2(k) = targets.density_R_eff_active_Mbpskm2;
    densityREffActiveStable_Mbpskm2(k) = targets.density_R_eff_active_stable_only_Mbpskm2;

    meanREffUser_Mbps(k) = targets.mean_R_eff_user / 1e6;
    pctlREffUser_Mbps(k) = targets.percentile_R_eff_user / 1e6;
    meanREffUserStable_Mbps(k) = targets.mean_R_eff_user_stable_only / 1e6;
    pctlREffUserStable_Mbps(k) = targets.percentile_R_eff_user_stable_only / 1e6;
    sumREffUser_Mbps(k) = targets.sum_R_eff_user_density;
    sumREffUserStable_Mbps(k) = targets.sum_R_eff_user_stable_only_density;
    rawSumREffUser_Mbps(k) = targets.raw_sum_R_eff_user / 1e6;
    rawSumREffUserStable_Mbps(k) = targets.raw_sum_R_eff_user_stable_only / 1e6;
    densityREffUser_Mbpskm2(k) = targets.density_R_eff_user_Mbpskm2;
    densityREffUserStable_Mbpskm2(k) = targets.density_R_eff_user_stable_only_Mbpskm2;

    meanTheta(k) = mean(fpRealModel.Theta_real(:), 'omitnan');

    finiteEN = fpRealModel.E_n_real(isfinite(fpRealModel.E_n_real));

    if ~isempty(finiteEN)
        meanEN_finite(k) = mean(finiteEN);
    end

    if isfield(fpRealModel,'avg_throughput_real') && ~isempty(fpRealModel.avg_throughput_real)

        meanCellAvgTp_Mbps(k) = mean(fpRealModel.avg_throughput_real(:), 'omitnan') / 1e6;

        stableVals = fpRealModel.avg_throughput_real(fpRealModel.stableCell_real);

        if ~isempty(stableVals)
            meanLittleStable_Mbps(k) = mean(stableVals, 'omitnan') / 1e6;
        end

    else
        meanCellAvgTp_Mbps(k) = NaN;
        meanLittleStable_Mbps(k) = NaN;
    end

    stableFrac(k) = mean(double(fpRealModel.stableCell_real(:)));
    stableRealFrac(k) = mean(double(all(fpRealModel.stableCell_real,1)));
    stableAreaFrac(k) = mean(targets.stable_area_fraction_per_real, 'omitnan');

end

%% ---------------------- Summary table ----------------------

summaryTable = table( ...
    epsilon_vec(:), ...
    epsilon_vec(:).^2, ...
    meanEIprobe(:), ...
    meanTp_Mbps(:), ...
    pctlTp_Mbps(:), ...
    meanTpStable_Mbps(:), ...
    pctlTpStable_Mbps(:), ...
    meanCoverage(:), ...
    meanCoverageStable(:), ...
    meanCoverageActive(:), ...
    meanCoverageActiveStable(:), ...
    meanCoverageUser(:), ...
    meanCoverageUserStable(:), ...
    meanREff_Mbps(:), ...
    pctlREff_Mbps(:), ...
    meanREffStable_Mbps(:), ...
    pctlREffStable_Mbps(:), ...
    sumREff_Mbps(:), ...
    sumREffStable_Mbps(:), ...
    rawSumREff_Mbps(:), ...
    rawSumREffStable_Mbps(:), ...
    densityREff_Mbpskm2(:), ...
    densityREffStable_Mbpskm2(:), ...
    meanREffActive_Mbps(:), ...
    pctlREffActive_Mbps(:), ...
    meanREffActiveStable_Mbps(:), ...
    pctlREffActiveStable_Mbps(:), ...
    sumREffActive_Mbps(:), ...
    sumREffActiveStable_Mbps(:), ...
    rawSumREffActive_Mbps(:), ...
    rawSumREffActiveStable_Mbps(:), ...
    densityREffActive_Mbpskm2(:), ...
    densityREffActiveStable_Mbpskm2(:), ...
    meanREffUser_Mbps(:), ...
    pctlREffUser_Mbps(:), ...
    meanREffUserStable_Mbps(:), ...
    pctlREffUserStable_Mbps(:), ...
    sumREffUser_Mbps(:), ...
    sumREffUserStable_Mbps(:), ...
    rawSumREffUser_Mbps(:), ...
    rawSumREffUserStable_Mbps(:), ...
    densityREffUser_Mbpskm2(:), ...
    densityREffUserStable_Mbpskm2(:), ...
    meanThetaPower(:), ...
    meanIbar(:), ...
    meanPavg_W(:), ...
    sumPavg_W(:), ...
    sumPavgStable_W(:), ...
    meanPon_W(:), ...
    sumPon_W(:), ...
    EE_original_MbitJ(:), ...
    EE_original_stable_MbitJ(:), ...
    EE_active_MbitJ(:), ...
    EE_active_stable_MbitJ(:), ...
    EE_user_MbitJ(:), ...
    EE_user_stable_MbitJ(:), ...
    meanTheta(:), ...
    meanEN_finite(:), ...
    meanCellAvgTp_Mbps(:), ...
    meanLittleStable_Mbps(:), ...
    stableFrac(:), ...
    stableRealFrac(:), ...
    stableAreaFrac(:), ...
    'VariableNames', { ...
    'epsilon', ...
    'epsilon2', ...
    'mean_EI_probe', ...
    'meanThroughput_Mbps', ...
    'percentileThroughput_Mbps', ...
    'meanThroughputStableOnly_Mbps', ...
    'percentileThroughputStableOnly_Mbps', ...
    'meanCoverage_original', ...
    'meanCoverage_original_stableOnly', ...
    'meanCoverage_active', ...
    'meanCoverage_active_stableOnly', ...
    'meanCoverage_user', ...
    'meanCoverage_user_stableOnly', ...
    'meanREff_original_Mbps', ...
    'percentileREff_original_Mbps', ...
    'meanREff_original_stableOnly_Mbps', ...
    'percentileREff_original_stableOnly_Mbps', ...
    'areaWeightedREff_original_Mbps', ...
    'areaWeightedREff_original_stableOnly_Mbps', ...
    'rawCellSumREff_original_Mbps', ...
    'rawCellSumREff_original_stableOnly_Mbps', ...
    'densityREff_original_Mbpskm2', ...
    'densityREff_original_stableOnly_Mbpskm2', ...
    'meanREff_active_Mbps', ...
    'percentileREff_active_Mbps', ...
    'meanREff_active_stableOnly_Mbps', ...
    'percentileREff_active_stableOnly_Mbps', ...
    'areaWeightedREff_active_Mbps', ...
    'areaWeightedREff_active_stableOnly_Mbps', ...
    'rawCellSumREff_active_Mbps', ...
    'rawCellSumREff_active_stableOnly_Mbps', ...
    'densityREff_active_Mbpskm2', ...
    'densityREff_active_stableOnly_Mbpskm2', ...
    'meanREff_user_Mbps', ...
    'percentileREff_user_Mbps', ...
    'meanREff_user_stableOnly_Mbps', ...
    'percentileREff_user_stableOnly_Mbps', ...
    'areaWeightedREff_user_Mbps', ...
    'areaWeightedREff_user_stableOnly_Mbps', ...
    'rawCellSumREff_user_Mbps', ...
    'rawCellSumREff_user_stableOnly_Mbps', ...
    'densityREff_user_Mbpskm2', ...
    'densityREff_user_stableOnly_Mbpskm2', ...
    'meanThetaPower', ...
    'meanScheduledRank_iBar', ...
    'meanPavg_W', ...
    'sumPavg_W', ...
    'sumPavgStableOnly_W', ...
    'meanPon_W', ...
    'sumPon_W', ...
    'EE_original_MbitJ', ...
    'EE_original_stableOnly_MbitJ', ...
    'EE_active_MbitJ', ...
    'EE_active_stableOnly_MbitJ', ...
    'EE_user_MbitJ', ...
    'EE_user_stableOnly_MbitJ', ...
    'meanTheta', ...
    'meanEN_finite', ...
    'meanCellAvgThroughput_Mbps', ...
    'meanLittleLawStableOnly_Mbps', ...
    'stableCellFraction', ...
    'stableRealizationFraction', ...
    'stableAreaFraction'});

disp(summaryTable);

%% ---------------------- Save results ----------------------
% Store the same named matrices that the plotting scripts use.
simSweep = struct();
simSweep.epsilon2_vec = epsilon_vec.^2;
simSweep.params = params;
simSweep.epsilon_vec = epsilon_vec;
simSweep.summaryTable = summaryTable;
simSweep.BS_locs = BS_locs;
simSweep.BS_all = BS_all;
simSweep.UE_locs_all = UE_locs_all;
simSweep.Vinner = Vinner;
simSweep.Vexp = Vexp;
simSweep.AreaUnion = AreaUnion;
simSweep.idx_inner = idx_inner;
simSweep.meanEIprobe = meanEIprobe;
simSweep.meanTp_Mbps = meanTp_Mbps;
simSweep.pctlTp_Mbps = pctlTp_Mbps;
simSweep.meanTpStable_Mbps = meanTpStable_Mbps;
simSweep.pctlTpStable_Mbps = pctlTpStable_Mbps;
simSweep.meanCoverage = meanCoverage;
simSweep.meanCoverageStable = meanCoverageStable;
simSweep.meanCoverageActive = meanCoverageActive;
simSweep.meanCoverageActiveStable = meanCoverageActiveStable;
simSweep.meanCoverageUser = meanCoverageUser;
simSweep.meanCoverageUserStable = meanCoverageUserStable;
simSweep.meanREff_Mbps = meanREff_Mbps;
simSweep.pctlREff_Mbps = pctlREff_Mbps;
simSweep.meanREffStable_Mbps = meanREffStable_Mbps;
simSweep.pctlREffStable_Mbps = pctlREffStable_Mbps;
simSweep.sumREff_Mbps = sumREff_Mbps;
simSweep.sumREffStable_Mbps = sumREffStable_Mbps;
simSweep.rawSumREff_Mbps = rawSumREff_Mbps;
simSweep.rawSumREffStable_Mbps = rawSumREffStable_Mbps;
simSweep.densityREff_Mbpskm2 = densityREff_Mbpskm2;
simSweep.densityREffStable_Mbpskm2 = densityREffStable_Mbpskm2;
simSweep.meanREffActive_Mbps = meanREffActive_Mbps;
simSweep.pctlREffActive_Mbps = pctlREffActive_Mbps;
simSweep.meanREffActiveStable_Mbps = meanREffActiveStable_Mbps;
simSweep.pctlREffActiveStable_Mbps = pctlREffActiveStable_Mbps;
simSweep.sumREffActive_Mbps = sumREffActive_Mbps;
simSweep.sumREffActiveStable_Mbps = sumREffActiveStable_Mbps;
simSweep.rawSumREffActive_Mbps = rawSumREffActive_Mbps;
simSweep.rawSumREffActiveStable_Mbps = rawSumREffActiveStable_Mbps;
simSweep.densityREffActive_Mbpskm2 = densityREffActive_Mbpskm2;
simSweep.densityREffActiveStable_Mbpskm2 = densityREffActiveStable_Mbpskm2;
simSweep.meanREffUser_Mbps = meanREffUser_Mbps;
simSweep.pctlREffUser_Mbps = pctlREffUser_Mbps;
simSweep.meanREffUserStable_Mbps = meanREffUserStable_Mbps;
simSweep.pctlREffUserStable_Mbps = pctlREffUserStable_Mbps;
simSweep.sumREffUser_Mbps = sumREffUser_Mbps;
simSweep.sumREffUserStable_Mbps = sumREffUserStable_Mbps;
simSweep.rawSumREffUser_Mbps = rawSumREffUser_Mbps;
simSweep.rawSumREffUserStable_Mbps = rawSumREffUserStable_Mbps;
simSweep.densityREffUser_Mbpskm2 = densityREffUser_Mbpskm2;
simSweep.densityREffUserStable_Mbpskm2 = densityREffUserStable_Mbpskm2;
simSweep.meanThetaPower = meanThetaPower;
simSweep.meanIbar = meanIbar;
simSweep.meanPavg_W = meanPavg_W;
simSweep.sumPavg_W = sumPavg_W;
simSweep.sumPavgStable_W = sumPavgStable_W;
simSweep.meanPon_W = meanPon_W;
simSweep.sumPon_W = sumPon_W;
simSweep.EE_original_MbitJ = EE_original_MbitJ;
simSweep.EE_original_stable_MbitJ = EE_original_stable_MbitJ;
simSweep.EE_active_MbitJ = EE_active_MbitJ;
simSweep.EE_active_stable_MbitJ = EE_active_stable_MbitJ;
simSweep.EE_user_MbitJ = EE_user_MbitJ;
simSweep.EE_user_stable_MbitJ = EE_user_stable_MbitJ;
simSweep.meanTheta = meanTheta;
simSweep.meanEN_finite = meanEN_finite;
simSweep.meanCellAvgTp_Mbps = meanCellAvgTp_Mbps;
simSweep.meanLittleStable_Mbps = meanLittleStable_Mbps;
simSweep.stableFrac = stableFrac;
simSweep.stableRealFrac = stableRealFrac;
simSweep.stableAreaFrac = stableAreaFrac;
simSweep.throughputScale = 1;
if saveFullModels
    simSweep.rankModelSweep = rankModelSweep;
    simSweep.rateModelSweep = rateModelSweep;
    simSweep.fpRealModelSweep = fpRealModelSweep;
    simSweep.targetsSweep = targetsSweep;
    simSweep.powerModelSweep = powerModelSweep;
end
if saveResults
    writetable(summaryTable,fullfile(outDir,'summary_epsilon.csv'));
    save(fullfile(outDir,'simSweep_PHY_MAC_MUMIMO_unpooled.mat'),'simSweep','-v7.3');
    export_globecom_final_metrics(simSweep,outDir);
    fprintf('Saved results in %s\n',outDir);
end

%% ---------------------- Optional plots ----------------------

if params.do_visualize

    set(groot, 'defaultTextInterpreter', 'latex');
    set(groot, 'defaultAxesTickLabelInterpreter', 'latex');
    set(groot, 'defaultLegendInterpreter', 'latex');

    figure('Color','w');
    plot(epsilon_vec, meanTp_Mbps, 'o-', 'LineWidth', 2, 'DisplayName', 'Overall');
    hold on;
    plot(epsilon_vec, meanTpStable_Mbps, 's--', 'LineWidth', 2, 'DisplayName', 'Stable only');
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Mean throughput [Mbps]');
    title('Mean throughput vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    figure('Color','w');
    plot(epsilon_vec, pctlTp_Mbps, 'o-', 'LineWidth', 2, 'DisplayName', 'Overall');
    hold on;
    plot(epsilon_vec, pctlTpStable_Mbps, 's--', 'LineWidth', 2, 'DisplayName', 'Stable only');
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel(sprintf('%.1f\\%% exceedance throughput [Mbps]', params.target_percentile));
    title(sprintf('%.1f\\%% exceedance throughput vs $\\varepsilon$ (unpooled)', params.target_percentile));
    legend('Location','best');
    hold off;

    figure('Color','w');
    plot(epsilon_vec, meanCoverage, 'o-', 'LineWidth', 2, 'DisplayName', 'Original, overall');
    hold on;
    plot(epsilon_vec, meanCoverageStable, 'o--', 'LineWidth', 2, 'DisplayName', 'Original, stable only');
    plot(epsilon_vec, meanCoverageActive, 's-', 'LineWidth', 2, 'DisplayName', 'Active-cell, overall');
    plot(epsilon_vec, meanCoverageActiveStable, 's--', 'LineWidth', 2, 'DisplayName', 'Active-cell, stable only');
    plot(epsilon_vec, meanCoverageUser, 'd-', 'LineWidth', 2, 'DisplayName', 'Present-user, overall');
    plot(epsilon_vec, meanCoverageUserStable, 'd--', 'LineWidth', 2, 'DisplayName', 'Present-user, stable only');
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Coverage');
    title('Coverage metrics vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    figure('Color','w');
    plot(epsilon_vec, meanREff_Mbps, 'o-', 'LineWidth', 2, 'DisplayName', 'Original, overall');
    hold on;
    plot(epsilon_vec, meanREffStable_Mbps, 'o--', 'LineWidth', 2, 'DisplayName', 'Original, stable only');
    plot(epsilon_vec, meanREffActive_Mbps, 's-', 'LineWidth', 2, 'DisplayName', 'Active-cell, overall');
    plot(epsilon_vec, meanREffActiveStable_Mbps, 's--', 'LineWidth', 2, 'DisplayName', 'Active-cell, stable only');
    plot(epsilon_vec, meanREffUser_Mbps, 'd-', 'LineWidth', 2, 'DisplayName', 'Present-user, overall');
    plot(epsilon_vec, meanREffUserStable_Mbps, 'd--', 'LineWidth', 2, 'DisplayName', 'Present-user, stable only');
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Mean $R_{\mathrm{eff}}$ [Mbps]');
    title('Mean effective throughput vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    figure('Color','w');
    plot(epsilon_vec, pctlREff_Mbps, 'o-', 'LineWidth', 2, 'DisplayName', 'Original, overall');
    hold on;
    plot(epsilon_vec, pctlREffStable_Mbps, 'o--', 'LineWidth', 2, 'DisplayName', 'Original, stable only');
    plot(epsilon_vec, pctlREffActive_Mbps, 's-', 'LineWidth', 2, 'DisplayName', 'Active-cell, overall');
    plot(epsilon_vec, pctlREffActiveStable_Mbps, 's--', 'LineWidth', 2, 'DisplayName', 'Active-cell, stable only');
    plot(epsilon_vec, pctlREffUser_Mbps, 'd-', 'LineWidth', 2, 'DisplayName', 'Present-user, overall');
    plot(epsilon_vec, pctlREffUserStable_Mbps, 'd--', 'LineWidth', 2, 'DisplayName', 'Present-user, stable only');
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel(sprintf('%.1f\\%% exceedance $R_{\\mathrm{eff}}$ [Mbps]', params.target_percentile));
    title(sprintf('%.1f\\%% exceedance effective throughput vs $\\varepsilon$ (unpooled)', params.target_percentile));
    legend('Location','best');
    hold off;

    figure('Color','w');
    plot(epsilon_vec, sumREff_Mbps, 'o-', 'LineWidth', 2, 'DisplayName', 'Original, overall');
    hold on;
    plot(epsilon_vec, sumREffStable_Mbps, 'o--', 'LineWidth', 2, 'DisplayName', 'Original, stable only');
    plot(epsilon_vec, sumREffActive_Mbps, 's-', 'LineWidth', 2, 'DisplayName', 'Active-cell, overall');
    plot(epsilon_vec, sumREffActiveStable_Mbps, 's--', 'LineWidth', 2, 'DisplayName', 'Active-cell, stable only');
    plot(epsilon_vec, sumREffUser_Mbps, 'd-', 'LineWidth', 2, 'DisplayName', 'Present-user, overall');
    plot(epsilon_vec, sumREffUserStable_Mbps, 'd--', 'LineWidth', 2, 'DisplayName', 'Present-user, stable only');
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Area-weighted $R_{\mathrm{eff}}$ [Mbps]');
    title('Area-weighted effective throughput vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    figure('Color','w');
    plot(epsilon_vec, rawSumREff_Mbps, 'o-', 'LineWidth', 2, 'DisplayName', 'Original, overall');
    hold on;
    plot(epsilon_vec, rawSumREffStable_Mbps, 'o--', 'LineWidth', 2, 'DisplayName', 'Original, stable only');
    plot(epsilon_vec, rawSumREffActive_Mbps, 's-', 'LineWidth', 2, 'DisplayName', 'Active-cell, overall');
    plot(epsilon_vec, rawSumREffActiveStable_Mbps, 's--', 'LineWidth', 2, 'DisplayName', 'Active-cell, stable only');
    plot(epsilon_vec, rawSumREffUser_Mbps, 'd-', 'LineWidth', 2, 'DisplayName', 'Present-user, overall');
    plot(epsilon_vec, rawSumREffUserStable_Mbps, 'd--', 'LineWidth', 2, 'DisplayName', 'Present-user, stable only');
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Raw cell-sum $R_{\mathrm{eff}}$ [Mbps]');
    title('Raw cell-sum effective throughput vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    figure('Color','w');
    plot(epsilon_vec, densityREff_Mbpskm2, 'o-', 'LineWidth', 2, 'DisplayName', 'Original, overall');
    hold on;
    plot(epsilon_vec, densityREffStable_Mbpskm2, 'o--', 'LineWidth', 2, 'DisplayName', 'Original, stable only');
    plot(epsilon_vec, densityREffActive_Mbpskm2, 's-', 'LineWidth', 2, 'DisplayName', 'Active-cell, overall');
    plot(epsilon_vec, densityREffActiveStable_Mbpskm2, 's--', 'LineWidth', 2, 'DisplayName', 'Active-cell, stable only');
    plot(epsilon_vec, densityREffUser_Mbpskm2, 'd-', 'LineWidth', 2, 'DisplayName', 'Present-user, overall');
    plot(epsilon_vec, densityREffUserStable_Mbpskm2, 'd--', 'LineWidth', 2, 'DisplayName', 'Present-user, stable only');
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('$R_{\mathrm{eff}}$ density [Mbps/km$^2$]');
    title('Effective throughput density vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    figure('Color','w');
    plot(epsilon_vec, stableFrac, 'o-', 'LineWidth', 2, 'DisplayName', 'Stable-cell fraction');
    hold on;
    plot(epsilon_vec, stableRealFrac, 's--', 'LineWidth', 2, 'DisplayName', 'Stable-realization fraction');
    plot(epsilon_vec, stableAreaFrac, 'd-.', 'LineWidth', 2, 'DisplayName', 'Stable-area fraction');
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Fraction');
    title('Stability fractions vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    figure('Color','w');
    hold on;

    for k = 1:N_eps
        tgt = targetsSweep{k};

        if isfield(tgt, 'network_cdf') && ~isempty(tgt.network_cdf)
            plot(tgt.network_cdf(:,1)/1e6, tgt.network_cdf(:,2), 'LineWidth', 2, ...
                'DisplayName', sprintf('$\\varepsilon = %.2f$', epsilon_vec(k)));
        end
    end

    grid on;
    xlabel('Throughput [Mbps]');
    ylabel('CDF');
    title('Overall network throughput CDFs (unpooled)');
    legend('Location','best');
    hold off;

    figure('Color','w');
    hold on;

    for k = 1:N_eps
        tgt = targetsSweep{k};

        if isfield(tgt, 'network_cdf_R_eff') && ~isempty(tgt.network_cdf_R_eff)
            plot(tgt.network_cdf_R_eff(:,1)/1e6, tgt.network_cdf_R_eff(:,2), 'LineWidth', 2, ...
                'DisplayName', sprintf('$\\varepsilon = %.2f$', epsilon_vec(k)));
        end
    end

    grid on;
    xlabel('$R_{\mathrm{eff}}$ [Mbps]');
    ylabel('CDF');
    title('Overall network $R_{\mathrm{eff}}$ CDFs, original coverage (unpooled)');
    legend('Location','best');
    hold off;

    % Coverage map for last epsilon, original coverage
    try
        kShow = N_eps;
        tgtShow = targetsSweep{kShow};

        plot_coverage_map_voronoi( ...
            BS_locs, Vinner, tgtShow.per_bs_mean_coverage, ...
            sprintf('Coverage map, original, unpooled, $\\varepsilon=%.2f$', epsilon_vec(kShow)) );

    catch ME
        warning('Coverage map helper failed: %s', ME.message);
    end


    figure('Color','w');
    plot(epsilon_vec, meanPavg_W, 'o-', 'LineWidth', 2, ...
        'DisplayName', 'Mean $P_{\mathrm{avg}}$');
    hold on;
    plot(epsilon_vec, meanPon_W, 's--', 'LineWidth', 2, ...
        'DisplayName', 'Mean $P_{\mathrm{on}}$');
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Power [W]');
    title('Power consumption vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    figure('Color','w');
    plot(epsilon_vec, sumPavg_W, 'o-', 'LineWidth', 2, 'DisplayName', 'Overall');
    hold on;
    plot(epsilon_vec, sumPavgStable_W, 's--', 'LineWidth', 2, 'DisplayName', 'Stable only');
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Network $P_{\mathrm{avg}}$ [W]');
    title('Network average power consumption vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    figure('Color','w');
    plot(epsilon_vec, meanIbar, 'o-', 'LineWidth', 2);
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Mean scheduled MU rank $\bar{i}$');
    title('Mean scheduled MU rank vs $\varepsilon$ (unpooled)');

    figure('Color','w');
    plot(epsilon_vec, EE_original_MbitJ, 'o-', 'LineWidth', 2, 'DisplayName', 'Original, overall');
    hold on;
    plot(epsilon_vec, EE_original_stable_MbitJ, 'o--', 'LineWidth', 2, 'DisplayName', 'Original, stable only');
    plot(epsilon_vec, EE_active_MbitJ, 's-', 'LineWidth', 2, 'DisplayName', 'Active-cell, overall');
    plot(epsilon_vec, EE_active_stable_MbitJ, 's--', 'LineWidth', 2, 'DisplayName', 'Active-cell, stable only');
    plot(epsilon_vec, EE_user_MbitJ, 'd-', 'LineWidth', 2, 'DisplayName', 'Present-user, overall');
    plot(epsilon_vec, EE_user_stable_MbitJ, 'd--', 'LineWidth', 2, 'DisplayName', 'Present-user, stable only');
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Energy efficiency [Mbit/J]');
    title('Energy efficiency vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

end
