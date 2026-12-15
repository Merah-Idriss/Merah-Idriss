function fpRealModel = SolveActivityFixedPointPerReal(rateModel, BS_locs, Vinner, params)
% SolveActivityFixedPointPerReal
% -------------------------------------------------------------------------
% One activity fixed point per UE realization.
%
% No pooling over realizations is used here.
% Each realization r gets:
%   - its own Cbar_n^(r)
%   - its own Theta^(r)
%   - its own queue metrics / stability / Little-law throughput
%
% The outer averaging over realizations is done later in
% PostProcessThroughputPerReal.
% -------------------------------------------------------------------------

N_BS   = rateModel.N_BS;
N_real = rateModel.N_real;
n_max  = rateModel.n_max;
m_max  = rateModel.m_max;

lambda_x = cell_arrival_rates_from_voronoi(Vinner, params.lambda_d, N_BS);
Fbar     = params.mu_d;

Theta_real          = nan(N_BS, N_real);
Cbar_n_real         = nan(N_BS, n_max, N_real);
pi0_real            = nan(N_BS, N_real);
a_n_real            = nan(N_BS, n_max, N_real);
rho_tail_real       = nan(N_BS, N_real);
E_n_real            = nan(N_BS, N_real);
avg_throughput_real = nan(N_BS, N_real);
stableCell_real     = false(N_BS, N_real);

converged_real      = false(1, N_real);
iter_count_real     = nan(1, N_real);

if isfield(params,'useParforInside') && ~isempty(params.useParforInside)
    useParforInside = logical(params.useParforInside);
else
    useParforInside = true;
end

if isfield(params,'Theta_init') && ~isempty(params.Theta_init) && numel(params.Theta_init)==N_BS
    Theta_init = params.Theta_init(:);
else
    Theta_init = ones(N_BS,1);
end

if useParforInside
    parfor r = 1:N_real
        [Theta_real(:,r), Cbar_n_real(:,:,r), pi0_real(:,r), a_n_real(:,:,r), ...
         rho_tail_real(:,r), E_n_real(:,r), avg_throughput_real(:,r), ...
         stableCell_real(:,r), converged_real(r), iter_count_real(r)] = ...
            solve_one_realization(rateModel.precomp{r}, rateModel.rankPMF, ...
            rateModel.BW_eff, rateModel.noise_lin, ...
            Theta_init, lambda_x, Fbar, ...
            N_BS, n_max, m_max, params);
    end
else
    for r = 1:N_real
        [Theta_real(:,r), Cbar_n_real(:,:,r), pi0_real(:,r), a_n_real(:,:,r), ...
         rho_tail_real(:,r), E_n_real(:,r), avg_throughput_real(:,r), ...
         stableCell_real(:,r), converged_real(r), iter_count_real(r)] = ...
            solve_one_realization(rateModel.precomp{r}, rateModel.rankPMF, ...
            rateModel.BW_eff, rateModel.noise_lin, ...
            Theta_init, lambda_x, Fbar, ...
            N_BS, n_max, m_max, params);
    end
end

fpRealModel = struct();
fpRealModel.Theta_real          = Theta_real;
fpRealModel.Cbar_n_real         = Cbar_n_real;
fpRealModel.pi0_real            = pi0_real;
fpRealModel.a_n_real            = a_n_real;
fpRealModel.rho_tail_real       = rho_tail_real;
fpRealModel.E_n_real            = E_n_real;
fpRealModel.avg_throughput_real = avg_throughput_real;
fpRealModel.stableCell_real     = stableCell_real;

fpRealModel.converged_real      = converged_real;
fpRealModel.iter_count_real     = iter_count_real;

fpRealModel.lambda_x            = lambda_x;
fpRealModel.cellArea            = lambda_x / params.lambda_d;

fpRealModel.Theta_mean_over_real   = mean(Theta_real, 2, 'omitnan');
fpRealModel.Cbar_n_mean_over_real  = mean(Cbar_n_real, 3, 'omitnan');

Etmp = E_n_real;
Etmp(~isfinite(Etmp)) = NaN;
fpRealModel.E_n_mean_over_real     = mean(Etmp, 2, 'omitnan');

end

% =========================================================================
% Local helpers
% =========================================================================
