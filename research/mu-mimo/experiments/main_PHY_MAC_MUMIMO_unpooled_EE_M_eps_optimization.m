% main_PHY_MAC_MUMIMO_unpooled_EE_M_eps_optimization.m
% Maximize all six EE measures over the sampled antenna and threshold grid.
% Run from the project root after setup_project. See README.md for inputs and units.

%% Project paths and output
projectRoot = fileparts(fileparts(mfilename('fullpath')));
addpath(projectRoot);
setup_project;
outDir = fullfile(projectRoot,'results','M');
if ~exist(outDir,'dir'), mkdir(outDir); end
saveResults = true;              % Write the summary and plotting matrices.
saveFullModels = false;          % Also include large intermediate objects in the MAT file.
params = struct();
rng(1);

%% ---------------------- Parameters ----------------------

% Geometry / traffic
params.lambda_BS = 4.93*1e-6;
ISD = 1/sqrt(params.lambda_BS);

area_side = 1000;
params.L = area_side;

% Reporting convention only. Underlying targets, coverage and power are unchanged.
throughputScale = (1200 / area_side)^2;    % = 1.2^2 = 1.44

params.rho_d = 200e6/1e6;          % fixed traffic density proxy
params.mu_d = 20e6;                % mean file size [bits]
params.lambda_flow_per_UE = 0.1;   % [flows/s/UE]

params.lambda_UE = params.rho_d/(params.mu_d*params.lambda_flow_per_UE);
params.lambda_d  = params.lambda_flow_per_UE * params.lambda_UE;

% PHY
params.BW = 90e6;

% Initial value, overwritten in M sweep
params.M_H = 4;
params.M_V = 6;
params.N_Tx = params.M_H * params.M_V;

params.f_c = 3.5e9;
params.P_Tx = 20;

params.noise_dBm = -174 + 10*log10(params.BW);

params.h_UT = 1.5;
params.h_BS = 50;
params.sigma_SF = 4;
params.beta = 3;
params.scenario = 'umi';
params.G_dBi = 0;

c = 3e8;
lambda_c = c / params.f_c;
params.d_H = 0.5 * lambda_c;
params.d_V = 0.5 * lambda_c;

% NLoS only
params.nlos_mode = 'finite-ray';
params.pas_dist = 'laplacian';
params.L_rays = 40;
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
params.n_max = 30;
params.m_max = 20;
params.S_sched = min(params.m_max, params.N_Tx);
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
params.N_group_pages = params.N_MC;
params.avgInterfererSeeds = false;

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
params.P0     = 80;      % [W] load-independent active power
params.P_ant  = 1.0;     % [W/antenna] per-antenna circuit/baseband power
params.eta_PA = 0.39;    % PA efficiency
params.c_MRT  = 0.10;    % [W/(antenna*scheduled UE)] MRT processing coefficient

%% ---------------------- Sweep vectors ----------------------

epsilon_vec = [0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1];

% M configurations: M = M_V x M_H
% Kept in increasing order.
M_V_vec = [2 4 4 6 8 6 8 16 12 16 16 24];
M_H_vec = [2 2 4 4 4 6 6  4  6 6  8  8];

M_tot_vec = M_V_vec .* M_H_vec;

N_eps = numel(epsilon_vec);
N_M   = numel(M_tot_vec);

M_label = cell(N_M,1);
for mm = 1:N_M
    M_label{mm} = sprintf('%d x %d', M_V_vec(mm), M_H_vec(mm));
end

fprintf('M execution / plotting order:\n');
for mm = 1:N_M
    fprintf('  M index %2d : M = %s = %d\n', mm, M_label{mm}, M_tot_vec(mm));
end
fprintf('\n');

%% ---------------------- Open parallel pool ----------------------

if params.useParforInside
    p = gcp('nocreate');
    if isempty(p), p = parpool('local'); end
    fprintf('Parallel pool active with %d workers.\n\n', p.NumWorkers);
end

%% ---------------------- Network constraints ----------------------

N_BS_desired = 7;

%% ---------------------- Network generation ----------------------

count = 0;
netTry = 0;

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

    if size(BS_locs,2) == N_BS_desired && size(BS_all,2) <= 11
        count = 1;
    end

    if mod(netTry, 20) == 0
        fprintf(' Network generation attempts: %d\n', netTry);
    end

end

S_inner = AreaUnion;

fprintf('Generated network:\n');
fprintf(' Inner BS count : %d\n', size(BS_locs,2));
fprintf(' Total BS count : %d\n', size(BS_all,2));
fprintf(' Union area : %.2f m^2 = %.4f km^2\n', S_inner, S_inner/1e6);
fprintf(' rho_d : %.4f\n', params.rho_d);
fprintf(' UE density : %.4e /m^2\n', params.lambda_UE);
fprintf(' Flow density : %.4e /s/m^2\n', params.lambda_d);
fprintf(' m_max / n_max : %d / %d\n', params.m_max, params.n_max);
fprintf(' ASA/ZSA [deg] : %.1f / %.1f\n', params.ASA_deg_nlos, params.ZSA_deg_nlos);
fprintf(' Throughput scaling factor : %.4f\n', throughputScale);
fprintf('\n');

%% ---------------------- Allocate sweep outputs ----------------------

rankModelSweep   = cell(N_M, N_eps);
rateModelSweep   = cell(N_M, N_eps);
fpRealModelSweep = cell(N_M, N_eps);
targetsSweep     = cell(N_M, N_eps);
powerModelSweep  = cell(N_M, N_eps);

meanTp_Mbps       = nan(N_M, N_eps);
pctlTp_Mbps       = nan(N_M, N_eps);
meanTpStable_Mbps = nan(N_M, N_eps);
pctlTpStable_Mbps = nan(N_M, N_eps);

meanTheta = nan(N_M, N_eps);
meanEN_finite = nan(N_M, N_eps);
meanCellAvgTp_Mbps = nan(N_M, N_eps);
meanLittleStable_Mbps = nan(N_M, N_eps);

stableFrac = nan(N_M, N_eps);
stableRealFrac = nan(N_M, N_eps);
stableAreaFrac = nan(N_M, N_eps);

meanEIprobe = nan(N_M, N_eps);

% Coverage summaries: NEVER scaled
meanCoverage = nan(N_M, N_eps);
meanCoverageStable = nan(N_M, N_eps);

meanCoverageActive = nan(N_M, N_eps);
meanCoverageActiveStable = nan(N_M, N_eps);

meanCoverageUser = nan(N_M, N_eps);
meanCoverageUserStable = nan(N_M, N_eps);

% Effective-throughput summaries using original coverage
meanREff_Mbps = nan(N_M, N_eps);
pctlREff_Mbps = nan(N_M, N_eps);
meanREffStable_Mbps = nan(N_M, N_eps);
pctlREffStable_Mbps = nan(N_M, N_eps);
sumREff_Mbps = nan(N_M, N_eps);
sumREffStable_Mbps = nan(N_M, N_eps);
rawSumREff_Mbps = nan(N_M, N_eps);
rawSumREffStable_Mbps = nan(N_M, N_eps);
densityREff_Mbpskm2 = nan(N_M, N_eps);
densityREffStable_Mbpskm2 = nan(N_M, N_eps);

% Effective-throughput summaries using active-cell coverage
meanREffActive_Mbps = nan(N_M, N_eps);
pctlREffActive_Mbps = nan(N_M, N_eps);
meanREffActiveStable_Mbps = nan(N_M, N_eps);
pctlREffActiveStable_Mbps = nan(N_M, N_eps);
sumREffActive_Mbps = nan(N_M, N_eps);
sumREffActiveStable_Mbps = nan(N_M, N_eps);
rawSumREffActive_Mbps = nan(N_M, N_eps);
rawSumREffActiveStable_Mbps = nan(N_M, N_eps);
densityREffActive_Mbpskm2 = nan(N_M, N_eps);
densityREffActiveStable_Mbpskm2 = nan(N_M, N_eps);

% Effective-throughput summaries using typical-present-user coverage
meanREffUser_Mbps = nan(N_M, N_eps);
pctlREffUser_Mbps = nan(N_M, N_eps);
meanREffUserStable_Mbps = nan(N_M, N_eps);
pctlREffUserStable_Mbps = nan(N_M, N_eps);
sumREffUser_Mbps = nan(N_M, N_eps);
sumREffUserStable_Mbps = nan(N_M, N_eps);
rawSumREffUser_Mbps = nan(N_M, N_eps);
rawSumREffUserStable_Mbps = nan(N_M, N_eps);
densityREffUser_Mbpskm2 = nan(N_M, N_eps);
densityREffUserStable_Mbpskm2 = nan(N_M, N_eps);

% Power / EE summaries
meanThetaPower = nan(N_M, N_eps);
meanIbar = nan(N_M, N_eps);

meanPavg_W = nan(N_M, N_eps);
sumPavg_W = nan(N_M, N_eps);
sumPavgStable_W = nan(N_M, N_eps);

sumPon_W = nan(N_M, N_eps);
meanPon_W = nan(N_M, N_eps);

% Overall EE
EE_original_MbitJ = nan(N_M, N_eps);
EE_active_MbitJ   = nan(N_M, N_eps);
EE_user_MbitJ     = nan(N_M, N_eps);

% Stable-only EE
EE_original_stable_MbitJ = nan(N_M, N_eps);
EE_active_stable_MbitJ   = nan(N_M, N_eps);
EE_user_stable_MbitJ     = nan(N_M, N_eps);

%% ============================================================
%  Double sweep: M and epsilon
% ============================================================

for mm = 1:N_M

    %% ---------------------- Update antenna configuration ----------------------

    params.M_V  = M_V_vec(mm);
    params.M_H  = M_H_vec(mm);
    params.N_Tx = params.M_V * params.M_H;

    % Do not schedule more users than m_max or than the number of antennas.
    params.S_sched = min(params.m_max, params.N_Tx);

    fprintf('\n');
    fprintf('############################################################\n');
    fprintf('M SWEEP %d / %d : M = %d x %d = %d antennas\n', ...
        mm, N_M, params.M_V, params.M_H, params.N_Tx);
    fprintf('S_sched = %d\n', params.S_sched);
    fprintf('############################################################\n\n');

    %% ---------------------- Epsilon sweep for current M ----------------------

    for k = 1:N_eps

        params.eps_greedy = epsilon_vec(k);

        fprintf('============================================================\n');
        fprintf('M sweep %d/%d, eps sweep %d/%d\n', mm, N_M, k, N_eps);
        fprintf('M = %d x %d = %d, epsilon = %.4f, epsilon^2 = %.4f\n', ...
            params.M_V, params.M_H, params.N_Tx, epsilon_vec(k), epsilon_vec(k)^2);
        fprintf('============================================================\n');

        %% Step 1: PMF

        fprintf('Step 1/6: Building MU-rank PMF (hazard, remaining set)...\n');

        tic;
        rankModel = BuildRankPMF(BS_locs, Vinner, params);
        t1 = toc;

        rankModelSweep{mm,k} = rankModel;

        nProbe = min(4,params.n_max);

        if isfield(rankModel,'E_I_corr') && ~isempty(rankModel.E_I_corr)
            meanEIprobe(mm,k) = mean(rankModel.E_I_corr(:, nProbe), 'omitnan');
        else
            meanEIprobe(mm,k) = NaN;
        end

        fprintf(' Done in %.2f s\n', t1);

        if isfield(rankModel,'proxy_name')
            fprintf(' Proxy type : %s\n', rankModel.proxy_name);
        end

        fprintf(' Mean E[I|N=%d] hazard : %.4f\n', ...
            nProbe, meanEIprobe(mm,k));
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

        fpRealModelSweep{mm,k} = fpRealModel;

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

        rateModelSweep{mm,k} = rateModel;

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

        targetsSweep{mm,k} = targets;

        fprintf(' Done in %.2f s\n', t5);

        %% Step 6: Power consumption / energy efficiency

        fprintf('Step 6/6: Computing power consumption and EE...\n');

        tic;
        powerModel = ComputePowerConsumptionMRT(rateModel, fpRealModel, params);
        t6 = toc;

        powerModelSweep{mm,k} = powerModel;

        fprintf(' Done in %.2f s\n', t6);

        %% ---------------------- Scaled throughput-like quantities ----------------------
        % Coverage is NOT scaled.
        % Power is NOT scaled.
        % Throughput-like metrics and EE numerators are scaled.

        scale = throughputScale;

        raw_sum_R_eff_scaled = scale * targets.raw_sum_R_eff;
        raw_sum_R_eff_stable_scaled = scale * targets.raw_sum_R_eff_stable_only;

        raw_sum_R_eff_active_scaled = scale * targets.raw_sum_R_eff_active;
        raw_sum_R_eff_active_stable_scaled = scale * targets.raw_sum_R_eff_active_stable_only;

        raw_sum_R_eff_user_scaled = scale * targets.raw_sum_R_eff_user;
        raw_sum_R_eff_user_stable_scaled = scale * targets.raw_sum_R_eff_user_stable_only;

        %% ---------------------- Energy efficiency ----------------------

        EE_original_MbitJ(mm,k) = raw_sum_R_eff_scaled / max(powerModel.sum_P_avg_W, eps) / 1e6;
        EE_original_stable_MbitJ(mm,k) = raw_sum_R_eff_stable_scaled / max(powerModel.sum_P_avg_stable_only_W, eps) / 1e6;

        EE_active_MbitJ(mm,k) = raw_sum_R_eff_active_scaled / max(powerModel.sum_P_avg_W, eps) / 1e6;
        EE_active_stable_MbitJ(mm,k) = raw_sum_R_eff_active_stable_scaled / max(powerModel.sum_P_avg_stable_only_W, eps) / 1e6;

        EE_user_MbitJ(mm,k) = raw_sum_R_eff_user_scaled / max(powerModel.sum_P_avg_W, eps) / 1e6;
        EE_user_stable_MbitJ(mm,k) = raw_sum_R_eff_user_stable_scaled / max(powerModel.sum_P_avg_stable_only_W, eps) / 1e6;

        %% ---------------------- Print results ----------------------

        fprintf('Results:\n');

        fprintf(' Mean throughput (overall, scaled) : %.4f Mbps\n', scale * targets.mean_throughput / 1e6);
        fprintf(' Mean throughput (stable only, scaled) : %.4f Mbps\n', scale * targets.mean_throughput_stable_only / 1e6);
        fprintf(' %.1f%% exceedance throughput (overall, scaled) : %.4f Mbps\n', ...
            params.target_percentile, scale * targets.percentile_throughput / 1e6);
        fprintf(' %.1f%% exceedance throughput (stable only, scaled) : %.4f Mbps\n', ...
            params.target_percentile, scale * targets.percentile_throughput_stable_only / 1e6);

        fprintf('\nCoverage metrics, not scaled:\n');
        fprintf(' Original coverage (overall) : %.4f\n', targets.coverage);
        fprintf(' Original coverage (stable only) : %.4f\n', targets.coverage_stable_only);

        fprintf(' Active-cell coverage (overall) : %.4f\n', targets.coverage_active);
        fprintf(' Active-cell coverage (stable only) : %.4f\n', targets.coverage_active_stable_only);

        fprintf(' Typical-present-user coverage (overall) : %.4f\n', targets.coverage_user);
        fprintf(' Typical-present-user coverage (stable only) : %.4f\n', targets.coverage_user_stable_only);

        fprintf('\nEffective throughput using original coverage, scaled:\n');
        fprintf(' Mean R_eff (overall) : %.4f Mbps\n', scale * targets.mean_R_eff / 1e6);
        fprintf(' Mean R_eff (stable only) : %.4f Mbps\n', scale * targets.mean_R_eff_stable_only / 1e6);
        fprintf(' Raw cell-sum R_eff (overall) : %.4f Mbps\n', raw_sum_R_eff_scaled / 1e6);
        fprintf(' Raw cell-sum R_eff (stable only) : %.4f Mbps\n', raw_sum_R_eff_stable_scaled / 1e6);

        fprintf('\nEffective throughput using active-cell coverage, scaled:\n');
        fprintf(' Mean R_eff_active (overall) : %.4f Mbps\n', scale * targets.mean_R_eff_active / 1e6);
        fprintf(' Mean R_eff_active (stable only) : %.4f Mbps\n', scale * targets.mean_R_eff_active_stable_only / 1e6);
        fprintf(' Raw cell-sum R_eff_active (overall) : %.4f Mbps\n', raw_sum_R_eff_active_scaled / 1e6);
        fprintf(' Raw cell-sum R_eff_active (stable only) : %.4f Mbps\n', raw_sum_R_eff_active_stable_scaled / 1e6);

        fprintf('\nEffective throughput using typical-present-user coverage, scaled:\n');
        fprintf(' Mean R_eff_user (overall) : %.4f Mbps\n', scale * targets.mean_R_eff_user / 1e6);
        fprintf(' Mean R_eff_user (stable only) : %.4f Mbps\n', scale * targets.mean_R_eff_user_stable_only / 1e6);
        fprintf(' Raw cell-sum R_eff_user (overall) : %.4f Mbps\n', raw_sum_R_eff_user_scaled / 1e6);
        fprintf(' Raw cell-sum R_eff_user (stable only) : %.4f Mbps\n', raw_sum_R_eff_user_stable_scaled / 1e6);

        fprintf('\nPower consumption model:\n');
        fprintf(' Mean scheduled MU rank i_bar : %.4f\n', powerModel.mean_i_bar);
        fprintf(' Mean activity used for power : %.4f\n', powerModel.mean_Theta);
        fprintf(' Mean P_on per BS : %.4f W\n', powerModel.mean_P_on_W);
        fprintf(' Mean P_avg per BS : %.4f W\n', powerModel.mean_P_avg_W);
        fprintf(' Sum P_avg network : %.4f W\n', powerModel.sum_P_avg_W);
        fprintf(' Sum P_avg stable-only : %.4f W\n', powerModel.sum_P_avg_stable_only_W);

        fprintf('\nEnergy efficiency, scaled numerator:\n');
        fprintf(' EE original coverage : %.4f Mbit/J\n', EE_original_MbitJ(mm,k));
        fprintf(' EE original coverage, stable only : %.4f Mbit/J\n', EE_original_stable_MbitJ(mm,k));

        fprintf(' EE active-cell coverage : %.4f Mbit/J\n', EE_active_MbitJ(mm,k));
        fprintf(' EE active-cell coverage, stable only : %.4f Mbit/J\n', EE_active_stable_MbitJ(mm,k));

        fprintf(' EE present-user coverage : %.4f Mbit/J\n', EE_user_MbitJ(mm,k));
        fprintf(' EE present-user coverage, stable only : %.4f Mbit/J\n', EE_user_stable_MbitJ(mm,k));

        fprintf('\n');

        %% ---------------------- Scalar summaries ----------------------

        % Throughput-like quantities: scaled
        meanTp_Mbps(mm,k) = scale * targets.mean_throughput / 1e6;
        pctlTp_Mbps(mm,k) = scale * targets.percentile_throughput / 1e6;
        meanTpStable_Mbps(mm,k) = scale * targets.mean_throughput_stable_only / 1e6;
        pctlTpStable_Mbps(mm,k) = scale * targets.percentile_throughput_stable_only / 1e6;

        % Coverage quantities: never scaled
        meanCoverage(mm,k) = targets.coverage;
        meanCoverageStable(mm,k) = targets.coverage_stable_only;

        meanCoverageActive(mm,k) = targets.coverage_active;
        meanCoverageActiveStable(mm,k) = targets.coverage_active_stable_only;

        meanCoverageUser(mm,k) = targets.coverage_user;
        meanCoverageUserStable(mm,k) = targets.coverage_user_stable_only;

        % Effective-throughput quantities: scaled
        meanREff_Mbps(mm,k) = scale * targets.mean_R_eff / 1e6;
        pctlREff_Mbps(mm,k) = scale * targets.percentile_R_eff / 1e6;
        meanREffStable_Mbps(mm,k) = scale * targets.mean_R_eff_stable_only / 1e6;
        pctlREffStable_Mbps(mm,k) = scale * targets.percentile_R_eff_stable_only / 1e6;
        sumREff_Mbps(mm,k) = scale * targets.sum_R_eff_density;
        sumREffStable_Mbps(mm,k) = scale * targets.sum_R_eff_stable_only_density;
        rawSumREff_Mbps(mm,k) = raw_sum_R_eff_scaled / 1e6;
        rawSumREffStable_Mbps(mm,k) = raw_sum_R_eff_stable_scaled / 1e6;
        densityREff_Mbpskm2(mm,k) = scale * targets.density_R_eff_Mbpskm2;
        densityREffStable_Mbpskm2(mm,k) = scale * targets.density_R_eff_stable_only_Mbpskm2;

        meanREffActive_Mbps(mm,k) = scale * targets.mean_R_eff_active / 1e6;
        pctlREffActive_Mbps(mm,k) = scale * targets.percentile_R_eff_active / 1e6;
        meanREffActiveStable_Mbps(mm,k) = scale * targets.mean_R_eff_active_stable_only / 1e6;
        pctlREffActiveStable_Mbps(mm,k) = scale * targets.percentile_R_eff_active_stable_only / 1e6;
        sumREffActive_Mbps(mm,k) = scale * targets.sum_R_eff_active_density;
        sumREffActiveStable_Mbps(mm,k) = scale * targets.sum_R_eff_active_stable_only_density;
        rawSumREffActive_Mbps(mm,k) = raw_sum_R_eff_active_scaled / 1e6;
        rawSumREffActiveStable_Mbps(mm,k) = raw_sum_R_eff_active_stable_scaled / 1e6;
        densityREffActive_Mbpskm2(mm,k) = scale * targets.density_R_eff_active_Mbpskm2;
        densityREffActiveStable_Mbpskm2(mm,k) = scale * targets.density_R_eff_active_stable_only_Mbpskm2;

        meanREffUser_Mbps(mm,k) = scale * targets.mean_R_eff_user / 1e6;
        pctlREffUser_Mbps(mm,k) = scale * targets.percentile_R_eff_user / 1e6;
        meanREffUserStable_Mbps(mm,k) = scale * targets.mean_R_eff_user_stable_only / 1e6;
        pctlREffUserStable_Mbps(mm,k) = scale * targets.percentile_R_eff_user_stable_only / 1e6;
        sumREffUser_Mbps(mm,k) = scale * targets.sum_R_eff_user_density;
        sumREffUserStable_Mbps(mm,k) = scale * targets.sum_R_eff_user_stable_only_density;
        rawSumREffUser_Mbps(mm,k) = raw_sum_R_eff_user_scaled / 1e6;
        rawSumREffUserStable_Mbps(mm,k) = raw_sum_R_eff_user_stable_scaled / 1e6;
        densityREffUser_Mbpskm2(mm,k) = scale * targets.density_R_eff_user_Mbpskm2;
        densityREffUserStable_Mbpskm2(mm,k) = scale * targets.density_R_eff_user_stable_only_Mbpskm2;

        % Non-throughput quantities: not scaled
        meanTheta(mm,k) = mean(fpRealModel.Theta_real(:), 'omitnan');

        finiteEN = fpRealModel.E_n_real(isfinite(fpRealModel.E_n_real));

        if ~isempty(finiteEN)
            meanEN_finite(mm,k) = mean(finiteEN);
        end

        if isfield(fpRealModel,'avg_throughput_real') && ~isempty(fpRealModel.avg_throughput_real)

            meanCellAvgTp_Mbps(mm,k) = scale * mean(fpRealModel.avg_throughput_real(:), 'omitnan') / 1e6;

            stableVals = fpRealModel.avg_throughput_real(fpRealModel.stableCell_real);

            if ~isempty(stableVals)
                meanLittleStable_Mbps(mm,k) = scale * mean(stableVals, 'omitnan') / 1e6;
            end

        else
            meanCellAvgTp_Mbps(mm,k) = NaN;
            meanLittleStable_Mbps(mm,k) = NaN;
        end

        stableFrac(mm,k) = mean(double(fpRealModel.stableCell_real(:)));
        stableRealFrac(mm,k) = mean(double(all(fpRealModel.stableCell_real,1)));
        stableAreaFrac(mm,k) = mean(targets.stable_area_fraction_per_real, 'omitnan');

        meanThetaPower(mm,k) = powerModel.mean_Theta;
        meanIbar(mm,k) = powerModel.mean_i_bar;

        meanPavg_W(mm,k) = powerModel.mean_P_avg_W;
        sumPavg_W(mm,k) = powerModel.sum_P_avg_W;
        sumPavgStable_W(mm,k) = powerModel.sum_P_avg_stable_only_W;

        sumPon_W(mm,k) = powerModel.sum_P_on_W;
        meanPon_W(mm,k) = powerModel.mean_P_on_W;

    end
end

%% ---------------------- Unconstrained EE maximization ----------------------

[bestEE_original_MbitJ, bestMidx_original, bestEpsIdx_original] = findBestFinite(EE_original_MbitJ);
[bestEE_original_stable_MbitJ, bestMidx_original_stable, bestEpsIdx_original_stable] = findBestFinite(EE_original_stable_MbitJ);

[bestEE_active_MbitJ, bestMidx_active, bestEpsIdx_active] = findBestFinite(EE_active_MbitJ);
[bestEE_active_stable_MbitJ, bestMidx_active_stable, bestEpsIdx_active_stable] = findBestFinite(EE_active_stable_MbitJ);

[bestEE_user_MbitJ, bestMidx_user, bestEpsIdx_user] = findBestFinite(EE_user_MbitJ);
[bestEE_user_stable_MbitJ, bestMidx_user_stable, bestEpsIdx_user_stable] = findBestFinite(EE_user_stable_MbitJ);

%% ---------------------- Print optimization results ----------------------

fprintf('\n============================================================\n');
fprintf('UNCONSTRAINED EE MAXIMIZATION RESULTS\n');
fprintf('Fixed rho_d = %.4f\n', params.rho_d);
fprintf('Throughput scaling factor = %.4f\n', throughputScale);
fprintf('============================================================\n');

printBestEE('Original coverage, overall', ...
    bestEE_original_MbitJ, bestMidx_original, bestEpsIdx_original, ...
    epsilon_vec, M_V_vec, M_H_vec, M_tot_vec);

printBestEE('Original coverage, stable only', ...
    bestEE_original_stable_MbitJ, bestMidx_original_stable, bestEpsIdx_original_stable, ...
    epsilon_vec, M_V_vec, M_H_vec, M_tot_vec);

printBestEE('Active-cell coverage, overall', ...
    bestEE_active_MbitJ, bestMidx_active, bestEpsIdx_active, ...
    epsilon_vec, M_V_vec, M_H_vec, M_tot_vec);

printBestEE('Active-cell coverage, stable only', ...
    bestEE_active_stable_MbitJ, bestMidx_active_stable, bestEpsIdx_active_stable, ...
    epsilon_vec, M_V_vec, M_H_vec, M_tot_vec);

printBestEE('Present-user coverage, overall', ...
    bestEE_user_MbitJ, bestMidx_user, bestEpsIdx_user, ...
    epsilon_vec, M_V_vec, M_H_vec, M_tot_vec);

printBestEE('Present-user coverage, stable only', ...
    bestEE_user_stable_MbitJ, bestMidx_user_stable, bestEpsIdx_user_stable, ...
    epsilon_vec, M_V_vec, M_H_vec, M_tot_vec);

fprintf('\n============================================================\n\n');

%% ---------------------- Summary table ----------------------

[MIDX_GRID, EPS_GRID] = ndgrid((1:N_M).', epsilon_vec(:));

M_V_GRID   = M_V_vec(MIDX_GRID);
M_H_GRID   = M_H_vec(MIDX_GRID);
M_TOT_GRID = M_tot_vec(MIDX_GRID);

M_config_col = M_label(MIDX_GRID(:));

summaryTable = table( ...
    MIDX_GRID(:), ...
    M_config_col(:), ...
    M_V_GRID(:), ...
    M_H_GRID(:), ...
    M_TOT_GRID(:), ...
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
    'M_index', ...
    'M_config', ...
    'M_V', ...
    'M_H', ...
    'M_total', ...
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
    'stableAreaFraction'} );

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
simSweep.M_V_vec = M_V_vec;
simSweep.M_H_vec = M_H_vec;
simSweep.M_tot_vec = M_tot_vec;
simSweep.M_label = M_label;
simSweep.throughputScale = throughputScale;
simSweep.bestEE_original_MbitJ = bestEE_original_MbitJ;
simSweep.bestMidx_original = bestMidx_original;
simSweep.bestEpsIdx_original = bestEpsIdx_original;
simSweep.bestEE_original_stable_MbitJ = bestEE_original_stable_MbitJ;
simSweep.bestMidx_original_stable = bestMidx_original_stable;
simSweep.bestEpsIdx_original_stable = bestEpsIdx_original_stable;
simSweep.bestEE_active_MbitJ = bestEE_active_MbitJ;
simSweep.bestMidx_active = bestMidx_active;
simSweep.bestEpsIdx_active = bestEpsIdx_active;
simSweep.bestEE_active_stable_MbitJ = bestEE_active_stable_MbitJ;
simSweep.bestMidx_active_stable = bestMidx_active_stable;
simSweep.bestEpsIdx_active_stable = bestEpsIdx_active_stable;
simSweep.bestEE_user_MbitJ = bestEE_user_MbitJ;
simSweep.bestMidx_user = bestMidx_user;
simSweep.bestEpsIdx_user = bestEpsIdx_user;
simSweep.bestEE_user_stable_MbitJ = bestEE_user_stable_MbitJ;
simSweep.bestMidx_user_stable = bestMidx_user_stable;
simSweep.bestEpsIdx_user_stable = bestEpsIdx_user_stable;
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
if saveFullModels
    simSweep.rankModelSweep = rankModelSweep;
    simSweep.rateModelSweep = rateModelSweep;
    simSweep.fpRealModelSweep = fpRealModelSweep;
    simSweep.targetsSweep = targetsSweep;
    simSweep.powerModelSweep = powerModelSweep;
end
if saveResults
    writetable(summaryTable,fullfile(outDir,'summary_EE_M_eps_scaled.csv'));
    save(fullfile(outDir,'simSweep_PHY_MAC_MUMIMO_unpooled_EE_M_eps_scaled.mat'),'simSweep','-v7.3');
    fprintf('Saved results in %s\n',outDir);
end

%% ---------------------- Optional plots ----------------------

if params.do_visualize

    set(groot, 'defaultTextInterpreter', 'latex');
    set(groot, 'defaultAxesTickLabelInterpreter', 'latex');
    set(groot, 'defaultLegendInterpreter', 'latex');

    FS_AX  = 13;
    FS_LBL = 15;
    FS_TTL = 15;
    FS_LGD = 12;

    %% ---------------- 3D EE surfaces: overall ----------------

    plotEESurface(epsilon_vec, M_label, EE_original_MbitJ, ...
        bestEpsIdx_original, bestMidx_original, bestEE_original_MbitJ, ...
        'EE surface, original coverage, overall', FS_AX, FS_LBL, FS_TTL, FS_LGD);

    plotEESurface(epsilon_vec, M_label, EE_active_MbitJ, ...
        bestEpsIdx_active, bestMidx_active, bestEE_active_MbitJ, ...
        'EE surface, active-cell coverage, overall', FS_AX, FS_LBL, FS_TTL, FS_LGD);

    plotEESurface(epsilon_vec, M_label, EE_user_MbitJ, ...
        bestEpsIdx_user, bestMidx_user, bestEE_user_MbitJ, ...
        'EE surface, present-user coverage, overall', FS_AX, FS_LBL, FS_TTL, FS_LGD);

    %% ---------------- 3D EE surfaces: stable-only ----------------

    plotEESurface(epsilon_vec, M_label, EE_original_stable_MbitJ, ...
        bestEpsIdx_original_stable, bestMidx_original_stable, bestEE_original_stable_MbitJ, ...
        'EE surface, original coverage, stable only', FS_AX, FS_LBL, FS_TTL, FS_LGD);

    plotEESurface(epsilon_vec, M_label, EE_active_stable_MbitJ, ...
        bestEpsIdx_active_stable, bestMidx_active_stable, bestEE_active_stable_MbitJ, ...
        'EE surface, active-cell coverage, stable only', FS_AX, FS_LBL, FS_TTL, FS_LGD);

    plotEESurface(epsilon_vec, M_label, EE_user_stable_MbitJ, ...
        bestEpsIdx_user_stable, bestMidx_user_stable, bestEE_user_stable_MbitJ, ...
        'EE surface, present-user coverage, stable only', FS_AX, FS_LBL, FS_TTL, FS_LGD);

    %% ---------------- Power surface ----------------

    figure('Color','w');
    surf(epsilon_vec, 1:N_M, sumPavg_W);
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$', 'FontSize', FS_LBL);
    ylabel('$M$ configuration', 'FontSize', FS_LBL);
    zlabel('Network $P_{\mathrm{avg}}$ [W]', 'FontSize', FS_LBL);
    title('Network average power consumption surface', 'FontSize', FS_TTL);
    set(gca, 'YTick', 1:N_M, 'YTickLabel', M_label, 'FontSize', FS_AX);
    view(45,30);
    colorbar;

    %% ---------------- Mean scheduled MU rank surface ----------------

    figure('Color','w');
    surf(epsilon_vec, 1:N_M, meanIbar);
    grid on;
    xlabel('Orthogonality threshold $\varepsilon$', 'FontSize', FS_LBL);
    ylabel('$M$ configuration', 'FontSize', FS_LBL);
    zlabel('Mean scheduled MU rank $\bar{i}$', 'FontSize', FS_LBL);
    title('Mean scheduled MU rank surface', 'FontSize', FS_TTL);
    set(gca, 'YTick', 1:N_M, 'YTickLabel', M_label, 'FontSize', FS_AX);
    view(45,30);
    colorbar;

end
