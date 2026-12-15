function rateModel = FinalizeRatesPerReal(rateModel, fpRealModel, params)
% FinalizeRatesPerReal
% -------------------------------------------------------------------------
% Finalization of unpooled rates / exact page-wise coverage per realization.
%
% For each realization r:
%   - use its own Theta_real(:,r)
%   - compute Cyn_per_real{b,r,n}
%   - compute SINRyi_per_real{b,r,i} : mean SINR over pages
%   - compute Pcovyi_per_real{b,r,i} : exact page-averaged coverage prob.
%
% No pooling over realizations is done here.
% -------------------------------------------------------------------------

requiredFields = {'precomp','rankPMF','BW_eff','noise_lin','N_BS','N_real','n_max','m_max'};

for k = 1:numel(requiredFields)
    if ~isfield(rateModel, requiredFields{k})
        error('FinalizeRatesPerReal: rateModel.%s is missing.', requiredFields{k});
    end
end

N_BS      = rateModel.N_BS;
N_real    = rateModel.N_real;
n_max     = rateModel.n_max;
m_max     = rateModel.m_max;
rankPMF   = rateModel.rankPMF;
BW_eff    = rateModel.BW_eff;
noise_lin = rateModel.noise_lin;
precomp   = rateModel.precomp;

if ~isfield(fpRealModel,'Theta_real') || isempty(fpRealModel.Theta_real)
    error('FinalizeRatesPerReal: fpRealModel.Theta_real is missing.');
end

if isfield(params,'theta_dB_th') && ~isempty(params.theta_dB_th)
    theta_lin = 10^(params.theta_dB_th/10);
else
    theta_lin = 10^(-5/10);
end

if isfield(params,'useParforInside') && ~isempty(params.useParforInside)
    useParforInside = logical(params.useParforInside);
else
    useParforInside = true;
end

Cyn_by_real  = cell(N_real,1);
SINR_by_real = cell(N_real,1);
Pcov_by_real = cell(N_real,1);

if useParforInside

    parfor r = 1:N_real
        [Cyn_by_real{r}, SINR_by_real{r}, Pcov_by_real{r}] = finalize_one_realization( ...
            precomp{r}, rankPMF, fpRealModel.Theta_real(:,r), ...
            BW_eff, noise_lin, theta_lin, N_BS, n_max, m_max);
    end

else

    for r = 1:N_real
        [Cyn_by_real{r}, SINR_by_real{r}, Pcov_by_real{r}] = finalize_one_realization( ...
            precomp{r}, rankPMF, fpRealModel.Theta_real(:,r), ...
            BW_eff, noise_lin, theta_lin, N_BS, n_max, m_max);
    end

end

Cyn_per_real    = cell(N_BS, N_real, n_max);
SINRyi_per_real = cell(N_BS, N_real, m_max);
Pcovyi_per_real = cell(N_BS, N_real, m_max);

for r = 1:N_real

    Cyn_col  = Cyn_by_real{r};
    SINR_col = SINR_by_real{r};
    Pcov_col = Pcov_by_real{r};

    for b = 1:N_BS

        for n = 1:n_max
            Cyn_per_real{b,r,n} = Cyn_col{b,n};
        end

        for i = 1:m_max
            SINRyi_per_real{b,r,i} = SINR_col{b,i};
            Pcovyi_per_real{b,r,i} = Pcov_col{b,i};
        end

    end

end

rateModel.Cyn_per_real    = Cyn_per_real;
rateModel.SINRyi_per_real = SINRyi_per_real;
rateModel.Pcovyi_per_real = Pcovyi_per_real;

rateModel.Cbar_n_mean_over_real = mean(fpRealModel.Cbar_n_real, 3, 'omitnan');
rateModel.theta_lin_used = theta_lin;

end
