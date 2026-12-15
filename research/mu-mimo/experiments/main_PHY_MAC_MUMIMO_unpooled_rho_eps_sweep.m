% main_PHY_MAC_MUMIMO_unpooled_rho_eps_sweep.m
% Sweep offered traffic and orthogonality threshold at a fixed array.
% Run from the project root after setup_project. See README.md for inputs and units.

%% Project paths and output
projectRoot = fileparts(fileparts(mfilename('fullpath')));
addpath(projectRoot);
setup_project;
outDir = fullfile(projectRoot,'results','rho');
if ~exist(outDir,'dir'), mkdir(outDir); end
saveResults = true;              % Write the summary and plotting matrices.
saveFullModels = false;          % Also include large intermediate objects in the MAT file.
params = struct();
rng(1);

%% ---------------------- Parameters ----------------------

% Geometry / traffic
params.lambda_BS = 4.93*1e-6;
ISD = 1/sqrt(params.lambda_BS);
area_side = 1200;
params.L = area_side;

params.mu_d = 20e6;                % mean file size [bits]
params.lambda_flow_per_UE = 0.1;   % [flows/s/UE]

% PHY
params.BW = 90e6;
params.M_H = 4;
params.M_V = 6;
params.N_Tx = params.M_H * params.M_V;

params.f_c = 3.5e9;
params.P_Tx = 20;

params.noise_dBm = -174 + 10*log10(params.BW);

params.h_UT = 1.5;
params.h_BS = 50;
params.sigma_SF = 4;
params.beta = 3.2;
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
params.N_real = 35;
params.N_MC = 350;

% Queue / fixed-point
params.max_iter = 200;
params.tol = 1e-3;
params.n_max = 30;                 % queue-state truncation / tail index
params.m_max = 20;                 % max MU rank
params.S_sched = min(params.m_max, params.N_Tx);     % scheduling cap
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

% Visualization / metrics
params.use_campbell_outside = true;
params.target_percentile = 95;
params.theta_dB_th = -6.7;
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

params.P_off  = 50;      % [W] sleep/idle-mode power
params.P0     = 80;     % [W] load-independent active power
params.P_ant  = 1.0;     % [W/antenna] per-antenna circuit/baseband power
params.eta_PA = 0.39;    % PA efficiency
params.c_MRT  = 0.10;    % [W/(antenna*scheduled UE)] MRT processing coefficient

%% ---------------------- Sweep vectors ----------------------

epsilon_vec = [0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 0.95];
rho_d_vec = [50 250 400];
% epsilon_vec = 0.2;

N_eps = numel(epsilon_vec);
N_rho = numel(rho_d_vec);

%% ---------------------- Open parallel pool ----------------------

if params.useParforInside
    p = gcp('nocreate');
    if isempty(p), p = parpool('local'); end
    fprintf('Parallel pool active with %d workers.\n\n', p.NumWorkers);
end

%% ---------------------- Network constraints ----------------------

N_BS_desired = 11;

% Use the same seed before each network generation so that the BS layout is
% as comparable as possible across rho_d values.
networkSeedBase = 12345;

%% ---------------------- Allocate sweep outputs ----------------------

rankModelSweep  = cell(N_rho, N_eps);
rateModelSweep  = cell(N_rho, N_eps);
fpRealModelSweep = cell(N_rho, N_eps);
targetsSweep    = cell(N_rho, N_eps);

BS_locs_sweep     = cell(N_rho,1);
BS_all_sweep      = cell(N_rho,1);
UE_locs_all_sweep = cell(N_rho,1);
Vinner_sweep      = cell(N_rho,1);
Vexp_sweep        = cell(N_rho,1);
AreaUnion_sweep   = nan(N_rho,1);
idx_inner_sweep   = cell(N_rho,1);

lambdaUE_sweep = nan(N_rho,1);
lambdaD_sweep  = nan(N_rho,1);

meanTp_Mbps = nan(N_rho, N_eps);
pctlTp_Mbps = nan(N_rho, N_eps);
meanTpStable_Mbps = nan(N_rho, N_eps);
pctlTpStable_Mbps = nan(N_rho, N_eps);

meanTheta = nan(N_rho, N_eps);
meanEN_finite = nan(N_rho, N_eps);
meanCellAvgTp_Mbps = nan(N_rho, N_eps);
meanLittleStable_Mbps = nan(N_rho, N_eps);

stableFrac = nan(N_rho, N_eps);
stableRealFrac = nan(N_rho, N_eps);
stableAreaFrac = nan(N_rho, N_eps);

meanEIprobe = nan(N_rho, N_eps);

% Coverage summaries: original / active-cell / typical-present-user
meanCoverage = nan(N_rho, N_eps);
meanCoverageStable = nan(N_rho, N_eps);

meanCoverageActive = nan(N_rho, N_eps);
meanCoverageActiveStable = nan(N_rho, N_eps);

meanCoverageUser = nan(N_rho, N_eps);
meanCoverageUserStable = nan(N_rho, N_eps);

% Effective-throughput summaries using original coverage
meanREff_Mbps = nan(N_rho, N_eps);
pctlREff_Mbps = nan(N_rho, N_eps);
meanREffStable_Mbps = nan(N_rho, N_eps);
pctlREffStable_Mbps = nan(N_rho, N_eps);
sumREff_Mbps = nan(N_rho, N_eps);
sumREffStable_Mbps = nan(N_rho, N_eps);

rawSumREff_Mbps = nan(N_rho, N_eps);
rawSumREffStable_Mbps = nan(N_rho, N_eps);
densityREff_Mbpskm2 = nan(N_rho, N_eps);
densityREffStable_Mbpskm2 = nan(N_rho, N_eps);

% Effective-throughput summaries using active-cell coverage
meanREffActive_Mbps = nan(N_rho, N_eps);
pctlREffActive_Mbps = nan(N_rho, N_eps);
meanREffActiveStable_Mbps = nan(N_rho, N_eps);
pctlREffActiveStable_Mbps = nan(N_rho, N_eps);
sumREffActive_Mbps = nan(N_rho, N_eps);
sumREffActiveStable_Mbps = nan(N_rho, N_eps);

rawSumREffActive_Mbps = nan(N_rho, N_eps);
rawSumREffActiveStable_Mbps = nan(N_rho, N_eps);
densityREffActive_Mbpskm2 = nan(N_rho, N_eps);
densityREffActiveStable_Mbpskm2 = nan(N_rho, N_eps);

% Effective-throughput summaries using typical-present-user coverage
meanREffUser_Mbps = nan(N_rho, N_eps);
pctlREffUser_Mbps = nan(N_rho, N_eps);
meanREffUserStable_Mbps = nan(N_rho, N_eps);
pctlREffUserStable_Mbps = nan(N_rho, N_eps);
sumREffUser_Mbps = nan(N_rho, N_eps);
sumREffUserStable_Mbps = nan(N_rho, N_eps);

rawSumREffUser_Mbps = nan(N_rho, N_eps);
rawSumREffUserStable_Mbps = nan(N_rho, N_eps);
densityREffUser_Mbpskm2 = nan(N_rho, N_eps);
densityREffUserStable_Mbpskm2 = nan(N_rho, N_eps);

%% ---------------------- Power / EE summaries ----------------------

powerModelSweep = cell(N_rho, N_eps);

meanThetaPower = nan(N_rho, N_eps);
meanIbar = nan(N_rho, N_eps);

meanPavg_W = nan(N_rho, N_eps);
sumPavg_W = nan(N_rho, N_eps);
sumPavgStable_W = nan(N_rho, N_eps);

sumPon_W = nan(N_rho, N_eps);
meanPon_W = nan(N_rho, N_eps);

EE_original_MbitJ = nan(N_rho, N_eps);
EE_original_stable_MbitJ = nan(N_rho, N_eps);

EE_active_MbitJ = nan(N_rho, N_eps);
EE_active_stable_MbitJ = nan(N_rho, N_eps);

EE_user_MbitJ = nan(N_rho, N_eps);
EE_user_stable_MbitJ = nan(N_rho, N_eps);

%% ---------------------- Sweep loop ----------------------

for rr = 1:N_rho

    %% ---------------------- Update traffic density ----------------------

    params.rho_d = rho_d_vec(rr) * 1e6 / 1e6;

    params.lambda_UE = params.rho_d / (params.mu_d * params.lambda_flow_per_UE);
    params.lambda_d  = params.lambda_flow_per_UE * params.lambda_UE;

    lambdaUE_sweep(rr) = params.lambda_UE;
    lambdaD_sweep(rr)  = params.lambda_d;

    fprintf('\n');
    fprintf('############################################################\n');
    fprintf('RHO SWEEP %d / %d : rho_d = %.2f\n', rr, N_rho, params.rho_d);
    fprintf('lambda_UE = %.4e /m^2, lambda_d = %.4e /s/m^2\n', ...
        params.lambda_UE, params.lambda_d);
    fprintf('############################################################\n\n');

    %% ---------------------- Network generation ----------------------

    count = 0;
    netTry = 0;

    rng(networkSeedBase);

    attempts = 0;
    while count == 0
        % Conditioning on a specific site count must not loop indefinitely.
        attempts = attempts + 1;
        if attempts > 500
            error('MUMIMO:Layout','No matching layout after 500 draws. Check site counts.');
        end

        netTry = netTry + 1;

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

        if size(BS_locs,2) == N_BS_desired && size(BS_all,2) == 19
            count = 1;
        end

        if mod(netTry, 18) == 0
            fprintf(' Network generation attempts for rho_d %.2f: %d\n', params.rho_d, netTry);
        end

    end

    S_inner = AreaUnion;

    BS_locs_sweep{rr}     = BS_locs;
    BS_all_sweep{rr}      = BS_all;
    UE_locs_all_sweep{rr} = UE_locs_all;
    Vinner_sweep{rr}      = Vinner;
    Vexp_sweep{rr}        = Vexp;
    AreaUnion_sweep(rr)   = AreaUnion;
    idx_inner_sweep{rr}   = idx_inner;

    fprintf('Generated network for rho_d = %.2f:\n', params.rho_d);
    fprintf(' Inner BS count : %d\n', size(BS_locs,2));
    fprintf(' Total BS count : %d\n', size(BS_all,2));
    fprintf(' Union area : %.2f m^2 = %.4f km^2\n', S_inner, S_inner/1e6);
    fprintf(' UE density : %.4e /m^2\n', params.lambda_UE);
    fprintf(' Flow density : %.4e /s/m^2\n', params.lambda_d);
    fprintf(' m_max / n_max : %d / %d\n', params.m_max, params.n_max);
    fprintf(' ASA/ZSA [deg] : %.1f / %.1f\n', params.ASA_deg_nlos, params.ZSA_deg_nlos);
    fprintf('\n');

    %% ---------------------- Epsilon sweep for current rho ----------------------

    for k = 1:N_eps

        params.eps_greedy = epsilon_vec(k);

        fprintf('============================================================\n');
        fprintf('rho sweep %d/%d, eps sweep %d/%d\n', rr, N_rho, k, N_eps);
        fprintf('rho_d = %.2f, epsilon = %.4f, epsilon^2 = %.4f\n', ...
            params.rho_d, epsilon_vec(k), epsilon_vec(k)^2);
        fprintf('============================================================\n');

        %% Step 1: PMF

        fprintf('Step 1/6: Building MU-rank PMF (hazard, remaining set)...\n');

        tic;
        rankModel = BuildRankPMF(BS_locs, Vinner, params);
        t1 = toc;

        rankModelSweep{rr,k} = rankModel;

        nProbe = min(4,params.n_max);

        if isfield(rankModel,'E_I_corr') && ~isempty(rankModel.E_I_corr)
            meanEIprobe(rr,k) = mean(rankModel.E_I_corr(:, nProbe), 'omitnan');
        else
            meanEIprobe(rr,k) = NaN;
        end

        fprintf(' Done in %.2f s\n', t1);

        if isfield(rankModel,'proxy_name')
            fprintf(' Proxy type : %s\n', rankModel.proxy_name);
        end

        fprintf(' Mean E[I|N=%d] hazard : %.4f\n', ...
            nProbe, meanEIprobe(rr,k));
        fprintf('\n');

        %% Step 2: Per-real PHY state rates precomputation

        fprintf('Step 2/6: Precomputing state-dependent PHY rates per realization...\n');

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

        fprintf('Step 3/6: Solving activity fixed point per realization...\n');

        tic;
        fpRealModel = SolveActivityFixedPointPerReal(rateModel, BS_locs, Vinner, params);
        t3 = toc;

        fpRealModelSweep{rr,k} = fpRealModel;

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

        fprintf('Step 4/6: Finalizing rates per realization...\n');

        tic;
        rateModel = FinalizeRatesPerReal(rateModel, fpRealModel, params);
        t4 = toc;

        rateModelSweep{rr,k} = rateModel;

        fprintf(' Done in %.2f s\n', t4);

        if isfield(rateModel, 'Cbar_n_mean_over_real') && ~isempty(rateModel.Cbar_n_mean_over_real)
            fprintf(' Final mean Cbar_n(:,1) over realizations: %.4f Mbps\n', ...
                mean(rateModel.Cbar_n_mean_over_real(:,1), 'omitnan') / 1e6);
        end

        fprintf('\n');

        %% Step 5: Throughput / exact coverage post-processing

        fprintf('Step 5/6: Post-processing throughput and exact coverage per realization...\n');

        tic;
        targets = PostProcessThroughputPerReal(BS_locs, Vinner, rateModel, fpRealModel, params, S_inner);
        t5 = toc;

        targetsSweep{rr,k} = targets;

        fprintf(' Done in %.2f s\n', t5);

        %% Step 6: Power consumption / energy efficiency

        fprintf('Step 6/6: Computing power consumption and energy efficiency...\n');

        tic;
        powerModel = ComputePowerConsumptionMRT(rateModel, fpRealModel, params);
        t6 = toc;

        powerModelSweep{rr,k} = powerModel;

        fprintf(' Done in %.2f s\n', t6);
        fprintf('\n');

        %% ---------------------- Print results ----------------------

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

        fprintf('\nPower consumption model:\n');
        fprintf(' Mean scheduled MU rank i_bar : %.4f\n', powerModel.mean_i_bar);
        fprintf(' Mean activity used for power : %.4f\n', powerModel.mean_Theta);
        fprintf(' Mean P_on per BS : %.4f W\n', powerModel.mean_P_on_W);
        fprintf(' Mean P_avg per BS : %.4f W\n', powerModel.mean_P_avg_W);
        fprintf(' Sum P_on network : %.4f W\n', powerModel.sum_P_on_W);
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

        %% ---------------------- Power / EE scalar summaries ----------------------

        meanThetaPower(rr,k) = powerModel.mean_Theta;
        meanIbar(rr,k) = powerModel.mean_i_bar;

        meanPavg_W(rr,k) = powerModel.mean_P_avg_W;
        sumPavg_W(rr,k) = powerModel.sum_P_avg_W;
        sumPavgStable_W(rr,k) = powerModel.sum_P_avg_stable_only_W;

        sumPon_W(rr,k) = powerModel.sum_P_on_W;
        meanPon_W(rr,k) = powerModel.mean_P_on_W;

        EE_original_MbitJ(rr,k) = targets.raw_sum_R_eff / max(powerModel.sum_P_avg_W, eps) / 1e6;
        EE_original_stable_MbitJ(rr,k) = targets.raw_sum_R_eff_stable_only / max(powerModel.sum_P_avg_stable_only_W, eps) / 1e6;

        EE_active_MbitJ(rr,k) = targets.raw_sum_R_eff_active / max(powerModel.sum_P_avg_W, eps) / 1e6;
        EE_active_stable_MbitJ(rr,k) = targets.raw_sum_R_eff_active_stable_only / max(powerModel.sum_P_avg_stable_only_W, eps) / 1e6;

        EE_user_MbitJ(rr,k) = targets.raw_sum_R_eff_user / max(powerModel.sum_P_avg_W, eps) / 1e6;
        EE_user_stable_MbitJ(rr,k) = targets.raw_sum_R_eff_user_stable_only / max(powerModel.sum_P_avg_stable_only_W, eps) / 1e6;

        %% ---------------------- Scalar summaries ----------------------

        meanTp_Mbps(rr,k) = targets.mean_throughput / 1e6;
        pctlTp_Mbps(rr,k) = targets.percentile_throughput / 1e6;
        meanTpStable_Mbps(rr,k) = targets.mean_throughput_stable_only / 1e6;
        pctlTpStable_Mbps(rr,k) = targets.percentile_throughput_stable_only / 1e6;

        meanCoverage(rr,k) = targets.coverage;
        meanCoverageStable(rr,k) = targets.coverage_stable_only;

        meanCoverageActive(rr,k) = targets.coverage_active;
        meanCoverageActiveStable(rr,k) = targets.coverage_active_stable_only;

        meanCoverageUser(rr,k) = targets.coverage_user;
        meanCoverageUserStable(rr,k) = targets.coverage_user_stable_only;

        meanREff_Mbps(rr,k) = targets.mean_R_eff / 1e6;
        pctlREff_Mbps(rr,k) = targets.percentile_R_eff / 1e6;
        meanREffStable_Mbps(rr,k) = targets.mean_R_eff_stable_only / 1e6;
        pctlREffStable_Mbps(rr,k) = targets.percentile_R_eff_stable_only / 1e6;
        sumREff_Mbps(rr,k) = targets.sum_R_eff_density;
        sumREffStable_Mbps(rr,k) = targets.sum_R_eff_stable_only_density;
        rawSumREff_Mbps(rr,k) = targets.raw_sum_R_eff / 1e6;
        rawSumREffStable_Mbps(rr,k) = targets.raw_sum_R_eff_stable_only / 1e6;
        densityREff_Mbpskm2(rr,k) = targets.density_R_eff_Mbpskm2;
        densityREffStable_Mbpskm2(rr,k) = targets.density_R_eff_stable_only_Mbpskm2;

        meanREffActive_Mbps(rr,k) = targets.mean_R_eff_active / 1e6;
        pctlREffActive_Mbps(rr,k) = targets.percentile_R_eff_active / 1e6;
        meanREffActiveStable_Mbps(rr,k) = targets.mean_R_eff_active_stable_only / 1e6;
        pctlREffActiveStable_Mbps(rr,k) = targets.percentile_R_eff_active_stable_only / 1e6;
        sumREffActive_Mbps(rr,k) = targets.sum_R_eff_active_density;
        sumREffActiveStable_Mbps(rr,k) = targets.sum_R_eff_active_stable_only_density;
        rawSumREffActive_Mbps(rr,k) = targets.raw_sum_R_eff_active / 1e6;
        rawSumREffActiveStable_Mbps(rr,k) = targets.raw_sum_R_eff_active_stable_only / 1e6;
        densityREffActive_Mbpskm2(rr,k) = targets.density_R_eff_active_Mbpskm2;
        densityREffActiveStable_Mbpskm2(rr,k) = targets.density_R_eff_active_stable_only_Mbpskm2;

        meanREffUser_Mbps(rr,k) = targets.mean_R_eff_user / 1e6;
        pctlREffUser_Mbps(rr,k) = targets.percentile_R_eff_user / 1e6;
        meanREffUserStable_Mbps(rr,k) = targets.mean_R_eff_user_stable_only / 1e6;
        pctlREffUserStable_Mbps(rr,k) = targets.percentile_R_eff_user_stable_only / 1e6;
        sumREffUser_Mbps(rr,k) = targets.sum_R_eff_user_density;
        sumREffUserStable_Mbps(rr,k) = targets.sum_R_eff_user_stable_only_density;
        rawSumREffUser_Mbps(rr,k) = targets.raw_sum_R_eff_user / 1e6;
        rawSumREffUserStable_Mbps(rr,k) = targets.raw_sum_R_eff_user_stable_only / 1e6;
        densityREffUser_Mbpskm2(rr,k) = targets.density_R_eff_user_Mbpskm2;
        densityREffUserStable_Mbpskm2(rr,k) = targets.density_R_eff_user_stable_only_Mbpskm2;

        meanTheta(rr,k) = mean(fpRealModel.Theta_real(:), 'omitnan');

        finiteEN = fpRealModel.E_n_real(isfinite(fpRealModel.E_n_real));

        if ~isempty(finiteEN)
            meanEN_finite(rr,k) = mean(finiteEN);
        end

        if isfield(fpRealModel,'avg_throughput_real') && ~isempty(fpRealModel.avg_throughput_real)

            meanCellAvgTp_Mbps(rr,k) = mean(fpRealModel.avg_throughput_real(:), 'omitnan') / 1e6;

            stableVals = fpRealModel.avg_throughput_real(fpRealModel.stableCell_real);

            if ~isempty(stableVals)
                meanLittleStable_Mbps(rr,k) = mean(stableVals, 'omitnan') / 1e6;
            end

        else
            meanCellAvgTp_Mbps(rr,k) = NaN;
            meanLittleStable_Mbps(rr,k) = NaN;
        end

        stableFrac(rr,k) = mean(double(fpRealModel.stableCell_real(:)));
        stableRealFrac(rr,k) = mean(double(all(fpRealModel.stableCell_real,1)));
        stableAreaFrac(rr,k) = mean(targets.stable_area_fraction_per_real, 'omitnan');

    end
end

%% ---------------------- Summary table ----------------------

[RHO_GRID, EPS_GRID] = ndgrid(rho_d_vec(:), epsilon_vec(:));

summaryTable = table( ...
    RHO_GRID(:), ...
    EPS_GRID(:), ...
    EPS_GRID(:).^2, ...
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
    'rho_d', ...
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
simSweep.rho_d_vec = rho_d_vec;
simSweep.BS_locs_sweep = BS_locs_sweep;
simSweep.BS_all_sweep = BS_all_sweep;
simSweep.UE_locs_all_sweep = UE_locs_all_sweep;
simSweep.Vinner_sweep = Vinner_sweep;
simSweep.Vexp_sweep = Vexp_sweep;
simSweep.AreaUnion_sweep = AreaUnion_sweep;
simSweep.idx_inner_sweep = idx_inner_sweep;
simSweep.lambdaUE_sweep = lambdaUE_sweep;
simSweep.lambdaD_sweep = lambdaD_sweep;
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
    writetable(summaryTable,fullfile(outDir,'summary_rho_epsilon.csv'));
    save(fullfile(outDir,'simSweep_PHY_MAC_MUMIMO_unpooled_rho_eps_sweep.mat'),'simSweep','-v7.3');
    fprintf('Saved results in %s\n',outDir);
end

%% ---------------------- Optional plots ----------------------

if params.do_visualize

    set(groot, 'defaultTextInterpreter', 'latex');
    set(groot, 'defaultAxesTickLabelInterpreter', 'latex');
    set(groot, 'defaultLegendInterpreter', 'latex');

    figure('Color','w');
    hold on;
    for rr = 1:N_rho
        plot(epsilon_vec, meanTp_Mbps(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));
        plot(epsilon_vec, meanTpStable_Mbps(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Mean throughput [Mbps]');
    title('Mean throughput vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Percentile throughput ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, pctlTp_Mbps(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, pctlTpStable_Mbps(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel(sprintf('%.1f\\%% exceedance throughput [Mbps]', params.target_percentile));
    title(sprintf('%.1f\\%% exceedance throughput vs $\\varepsilon$ (unpooled)', params.target_percentile));
    legend('Location','best');
    hold off;

    %% ---------------- Original coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, meanCoverage(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, meanCoverageStable(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Coverage');
    title('Original coverage vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Active-cell coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, meanCoverageActive(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, meanCoverageActiveStable(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Coverage');
    title('Active-cell coverage vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Present-user coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, meanCoverageUser(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, meanCoverageUserStable(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Coverage');
    title('Present-user coverage vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Mean R_eff, original coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, meanREff_Mbps(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, meanREffStable_Mbps(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Mean $R_{\mathrm{eff}}$ [Mbps]');
    title('Mean effective throughput vs $\varepsilon$, original coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Mean R_eff, active-cell coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, meanREffActive_Mbps(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, meanREffActiveStable_Mbps(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Mean $R_{\mathrm{eff}}$ [Mbps]');
    title('Mean effective throughput vs $\varepsilon$, active-cell coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Mean R_eff, present-user coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, meanREffUser_Mbps(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, meanREffUserStable_Mbps(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Mean $R_{\mathrm{eff}}$ [Mbps]');
    title('Mean effective throughput vs $\varepsilon$, present-user coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Percentile R_eff, original coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, pctlREff_Mbps(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, pctlREffStable_Mbps(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel(sprintf('%.1f\\%% exceedance $R_{\\mathrm{eff}}$ [Mbps]', params.target_percentile));
    title(sprintf('%.1f\\%% exceedance $R_{\\mathrm{eff}}$ vs $\\varepsilon$, original coverage (unpooled)', params.target_percentile));
    legend('Location','best');
    hold off;

    %% ---------------- Percentile R_eff, active-cell coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, pctlREffActive_Mbps(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, pctlREffActiveStable_Mbps(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel(sprintf('%.1f\\%% exceedance $R_{\\mathrm{eff}}$ [Mbps]', params.target_percentile));
    title(sprintf('%.1f\\%% exceedance $R_{\\mathrm{eff}}$ vs $\\varepsilon$, active-cell coverage (unpooled)', params.target_percentile));
    legend('Location','best');
    hold off;

    %% ---------------- Percentile R_eff, present-user coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, pctlREffUser_Mbps(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, pctlREffUserStable_Mbps(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel(sprintf('%.1f\\%% exceedance $R_{\\mathrm{eff}}$ [Mbps]', params.target_percentile));
    title(sprintf('%.1f\\%% exceedance $R_{\\mathrm{eff}}$ vs $\\varepsilon$, present-user coverage (unpooled)', params.target_percentile));
    legend('Location','best');
    hold off;

    %% ---------------- Area-weighted R_eff, original coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, sumREff_Mbps(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, sumREffStable_Mbps(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Area-weighted $R_{\mathrm{eff}}$ [Mbps]');
    title('Area-weighted $R_{\mathrm{eff}}$ vs $\varepsilon$, original coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Area-weighted R_eff, active-cell coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, sumREffActive_Mbps(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, sumREffActiveStable_Mbps(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Area-weighted $R_{\mathrm{eff}}$ [Mbps]');
    title('Area-weighted $R_{\mathrm{eff}}$ vs $\varepsilon$, active-cell coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Area-weighted R_eff, present-user coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, sumREffUser_Mbps(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, sumREffUserStable_Mbps(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Area-weighted $R_{\mathrm{eff}}$ [Mbps]');
    title('Area-weighted $R_{\mathrm{eff}}$ vs $\varepsilon$, present-user coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Raw cell-sum R_eff, original coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, rawSumREff_Mbps(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, rawSumREffStable_Mbps(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Raw cell-sum $R_{\mathrm{eff}}$ [Mbps]');
    title('Raw cell-sum $R_{\mathrm{eff}}$ vs $\varepsilon$, original coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Raw cell-sum R_eff, active-cell coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, rawSumREffActive_Mbps(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, rawSumREffActiveStable_Mbps(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Raw cell-sum $R_{\mathrm{eff}}$ [Mbps]');
    title('Raw cell-sum $R_{\mathrm{eff}}$ vs $\varepsilon$, active-cell coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Raw cell-sum R_eff, present-user coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, rawSumREffUser_Mbps(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, rawSumREffUserStable_Mbps(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Raw cell-sum $R_{\mathrm{eff}}$ [Mbps]');
    title('Raw cell-sum $R_{\mathrm{eff}}$ vs $\varepsilon$, present-user coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- R_eff density, original coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, densityREff_Mbpskm2(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, densityREffStable_Mbpskm2(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('$R_{\mathrm{eff}}$ density [Mbps/km$^2$]');
    title('$R_{\mathrm{eff}}$ density vs $\varepsilon$, original coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- R_eff density, active-cell coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, densityREffActive_Mbpskm2(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, densityREffActiveStable_Mbpskm2(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('$R_{\mathrm{eff}}$ density [Mbps/km$^2$]');
    title('$R_{\mathrm{eff}}$ density vs $\varepsilon$, active-cell coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- R_eff density, present-user coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, densityREffUser_Mbpskm2(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, densityREffUserStable_Mbpskm2(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('$R_{\mathrm{eff}}$ density [Mbps/km$^2$]');
    title('$R_{\mathrm{eff}}$ density vs $\varepsilon$, present-user coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Mean Pavg / Pon ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, meanPavg_W(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Mean $P_{\\mathrm{avg}}$, $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, meanPon_W(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Mean $P_{\\mathrm{on}}$, $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Power [W]');
    title('Mean per-BS power consumption vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Network Pavg ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, sumPavg_W(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, sumPavgStable_W(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Network $P_{\mathrm{avg}}$ [W]');
    title('Network average power consumption vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Mean scheduled MU rank ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, meanIbar(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('$\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Mean scheduled MU rank $\bar{i}$');
    title('Mean scheduled MU rank vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- EE, original coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, EE_original_MbitJ(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, EE_original_stable_MbitJ(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Energy efficiency [Mbit/J]');
    title('Energy efficiency vs $\varepsilon$, original coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- EE, active-cell coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, EE_active_MbitJ(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, EE_active_stable_MbitJ(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Energy efficiency [Mbit/J]');
    title('Energy efficiency vs $\varepsilon$, active-cell coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- EE, present-user coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, EE_user_MbitJ(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Overall $\\rho_d = %.0f$', rho_d_vec(rr)));

        plot(epsilon_vec, EE_user_stable_MbitJ(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('Stable only $\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Energy efficiency [Mbit/J]');
    title('Energy efficiency vs $\varepsilon$, present-user coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Stable-cell fraction ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, stableFrac(rr,:), 'o-', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('$\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Fraction');
    title('Stable-cell fraction vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Stable-realization fraction ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, stableRealFrac(rr,:), 's--', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('$\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Fraction');
    title('Stable-realization fraction vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Stable-area fraction ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        plot(epsilon_vec, stableAreaFrac(rr,:), 'd-.', ...
            'LineWidth', 2, ...
            'DisplayName', sprintf('$\\rho_d = %.0f$', rho_d_vec(rr)));
    end

    grid on;
    xlabel('Orthogonality threshold $\varepsilon$');
    ylabel('Fraction');
    title('Stable-area fraction vs $\varepsilon$ (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Overall network throughput CDFs ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        for k = 1:N_eps

            tgt = targetsSweep{rr,k};

            if isfield(tgt, 'network_cdf') && ~isempty(tgt.network_cdf)
                plot(tgt.network_cdf(:,1)/1e6, tgt.network_cdf(:,2), ...
                    'LineWidth', 2, ...
                    'DisplayName', sprintf('$\\rho_d = %.0f$, $\\varepsilon = %.2f$', ...
                    rho_d_vec(rr), epsilon_vec(k)));
            end

        end
    end

    grid on;
    xlabel('Throughput [Mbps]');
    ylabel('CDF');
    title('Overall network throughput CDFs (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Overall network R_eff CDFs, original coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        for k = 1:N_eps

            tgt = targetsSweep{rr,k};

            if isfield(tgt, 'network_cdf_R_eff') && ~isempty(tgt.network_cdf_R_eff)
                plot(tgt.network_cdf_R_eff(:,1)/1e6, tgt.network_cdf_R_eff(:,2), ...
                    'LineWidth', 2, ...
                    'DisplayName', sprintf('$\\rho_d = %.0f$, $\\varepsilon = %.2f$', ...
                    rho_d_vec(rr), epsilon_vec(k)));
            end

        end
    end

    grid on;
    xlabel('$R_{\mathrm{eff}}$ [Mbps]');
    ylabel('CDF');
    title('Overall network $R_{\mathrm{eff}}$ CDFs, original coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Overall network R_eff CDFs, active-cell coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        for k = 1:N_eps

            tgt = targetsSweep{rr,k};

            if isfield(tgt, 'network_cdf_R_eff_active') && ~isempty(tgt.network_cdf_R_eff_active)
                plot(tgt.network_cdf_R_eff_active(:,1)/1e6, tgt.network_cdf_R_eff_active(:,2), ...
                    'LineWidth', 2, ...
                    'DisplayName', sprintf('$\\rho_d = %.0f$, $\\varepsilon = %.2f$', ...
                    rho_d_vec(rr), epsilon_vec(k)));
            end

        end
    end

    grid on;
    xlabel('$R_{\mathrm{eff}}$ [Mbps]');
    ylabel('CDF');
    title('Overall network $R_{\mathrm{eff}}$ CDFs, active-cell coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Overall network R_eff CDFs, present-user coverage ----------------
    figure('Color','w');
    hold on;

    for rr = 1:N_rho
        for k = 1:N_eps

            tgt = targetsSweep{rr,k};

            if isfield(tgt, 'network_cdf_R_eff_user') && ~isempty(tgt.network_cdf_R_eff_user)
                plot(tgt.network_cdf_R_eff_user(:,1)/1e6, tgt.network_cdf_R_eff_user(:,2), ...
                    'LineWidth', 2, ...
                    'DisplayName', sprintf('$\\rho_d = %.0f$, $\\varepsilon = %.2f$', ...
                    rho_d_vec(rr), epsilon_vec(k)));
            end

        end
    end

    grid on;
    xlabel('$R_{\mathrm{eff}}$ [Mbps]');
    ylabel('CDF');
    title('Overall network $R_{\mathrm{eff}}$ CDFs, present-user coverage (unpooled)');
    legend('Location','best');
    hold off;

    %% ---------------- Coverage map for last rho_d and last epsilon ----------------
    try
        rrShow = N_rho;
        kShow  = N_eps;

        tgtShow = targetsSweep{rrShow,kShow};

        plot_coverage_map_voronoi( ...
            BS_locs_sweep{rrShow}, Vinner_sweep{rrShow}, tgtShow.per_bs_mean_coverage, ...
            sprintf('Coverage map, original, unpooled, $\\rho_d=%.0f$, $\\varepsilon=%.2f$', ...
            rho_d_vec(rrShow), epsilon_vec(kShow)) );

    catch ME
        warning('Coverage map helper failed: %s', ME.message);
    end

end
