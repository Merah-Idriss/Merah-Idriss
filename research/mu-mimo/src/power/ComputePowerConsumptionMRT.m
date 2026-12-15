function powerModel = ComputePowerConsumptionMRT(rateModel, fpRealModel, params)
% ComputePowerConsumptionMRT
% -------------------------------------------------------------------------
% Implements:
%
% P_avg,x = (1-Theta_x) P_off + Theta_x P_on,x
%
% P_on,x = P0 + M P_ant + P_Tx/eta_PA + c_MRT M i_bar_x
%
% i_bar_x = sum_{n>=1} pi_n^(x) sum_i i p_{i,n}^(x)
%
% The computation is done per realization first, then averaged.
% -------------------------------------------------------------------------

N_BS   = rateModel.N_BS;
N_real = rateModel.N_real;
n_max  = rateModel.n_max;
m_max  = rateModel.m_max;

rankPMF = rateModel.rankPMF;

Theta_real     = fpRealModel.Theta_real;
pi0_real       = fpRealModel.pi0_real;
a_n_real       = fpRealModel.a_n_real;
rho_tail_real  = fpRealModel.rho_tail_real;
stableCellReal = fpRealModel.stableCell_real;

M = params.N_Tx;

P_off  = params.P_off;
P0     = params.P0;
P_ant  = params.P_ant;
eta_PA = params.eta_PA;
c_MRT  = params.c_MRT;
P_Tx   = params.P_Tx;

rankTableN = size(rankPMF, 2);

i_mean_n_b = zeros(N_BS, n_max);

for b = 1:N_BS
    for n = 1:n_max
        n_idx = min(n, rankTableN);
        p_i = rankPMF(1:m_max, n_idx, b);
        i_vec = (1:m_max).';
        i_mean_n_b(b,n) = sum(i_vec .* p_i(:));
    end
end

i_bar_real = nan(N_BS, N_real);

for r = 1:N_real
    for b = 1:N_BS

        pi0_b = pi0_real(b,r);
        rho_b = rho_tail_real(b,r);

        if ~isfinite(pi0_b) || pi0_b < 0
            i_bar_real(b,r) = NaN;
            continue;
        end

        a_vec = squeeze(a_n_real(b,:,r));
        a_vec = a_vec(:).';

        head = 0;

        for n = 1:n_max
            pi_n = pi0_b * a_vec(n);
            head = head + pi_n * i_mean_n_b(b,n);
        end

        aS = a_vec(n_max);

        if isfinite(rho_b) && rho_b >= 0 && rho_b < 1
            tailMass = pi0_b * aS * rho_b / max(1-rho_b, eps);
            tail = tailMass * i_mean_n_b(b,n_max);
            i_bar_real(b,r) = head + tail;
        else
            % Robust fallback for unstable cells:
            % if the queue tail is unstable, approximate the non-empty
            % scheduled rank by the saturated state n_max.
            Theta_b = Theta_real(b,r);
            if isfinite(Theta_b)
                i_bar_real(b,r) = max(0,min(1,Theta_b)) * i_mean_n_b(b,n_max);
            else
                i_bar_real(b,r) = NaN;
            end
        end

    end
end

P_on_real = nan(N_BS, N_real);
P_avg_real = nan(N_BS, N_real);

for r = 1:N_real
    for b = 1:N_BS

        i_bar_br = i_bar_real(b,r);
        Theta_br = Theta_real(b,r);

        if ~isfinite(i_bar_br)
            i_bar_br = 0;
        end

        if ~isfinite(Theta_br)
            Theta_br = 1;
        end

        Theta_br = min(max(Theta_br,0),1);

        P_on_real(b,r) = P0 + M*P_ant + P_Tx/max(eta_PA,eps) + c_MRT*M*i_bar_br;

        P_avg_real(b,r) = (1-Theta_br)*P_off + Theta_br*P_on_real(b,r);

    end
end

sum_P_avg_per_real = nan(N_real,1);
sum_P_on_per_real  = nan(N_real,1);

sum_P_avg_stable_only_per_real = nan(N_real,1);
sum_P_on_stable_only_per_real  = nan(N_real,1);

for r = 1:N_real

    vals = P_avg_real(:,r);
    vals = vals(isfinite(vals));
    if ~isempty(vals)
        sum_P_avg_per_real(r) = sum(vals);
    end

    valsOn = P_on_real(:,r);
    valsOn = valsOn(isfinite(valsOn));
    if ~isempty(valsOn)
        sum_P_on_per_real(r) = sum(valsOn);
    end

    stableMask = stableCellReal(:,r);

    valsSt = P_avg_real(stableMask,r);
    valsSt = valsSt(isfinite(valsSt));
    if ~isempty(valsSt)
        sum_P_avg_stable_only_per_real(r) = sum(valsSt);
    end

    valsOnSt = P_on_real(stableMask,r);
    valsOnSt = valsOnSt(isfinite(valsOnSt));
    if ~isempty(valsOnSt)
        sum_P_on_stable_only_per_real(r) = sum(valsOnSt);
    end

end

powerModel = struct();

powerModel.i_mean_n_b = i_mean_n_b;
powerModel.i_bar_real = i_bar_real;
powerModel.i_bar_mean_over_real = mean(i_bar_real, 2, 'omitnan');

powerModel.Theta_real = Theta_real;
powerModel.Theta_mean_over_real = mean(Theta_real, 2, 'omitnan');

powerModel.P_on_real_W = P_on_real;
powerModel.P_avg_real_W = P_avg_real;

powerModel.P_on_mean_over_real_W = mean(P_on_real, 2, 'omitnan');
powerModel.P_avg_mean_over_real_W = mean(P_avg_real, 2, 'omitnan');

powerModel.sum_P_avg_per_real_W = sum_P_avg_per_real;
powerModel.sum_P_on_per_real_W = sum_P_on_per_real;

powerModel.sum_P_avg_stable_only_per_real_W = sum_P_avg_stable_only_per_real;
powerModel.sum_P_on_stable_only_per_real_W = sum_P_on_stable_only_per_real;

powerModel.sum_P_avg_W = mean(sum_P_avg_per_real, 'omitnan');
powerModel.sum_P_on_W = mean(sum_P_on_per_real, 'omitnan');

powerModel.sum_P_avg_stable_only_W = mean(sum_P_avg_stable_only_per_real, 'omitnan');
powerModel.sum_P_on_stable_only_W = mean(sum_P_on_stable_only_per_real, 'omitnan');

powerModel.mean_P_avg_W = mean(P_avg_real(:), 'omitnan');
powerModel.mean_P_on_W = mean(P_on_real(:), 'omitnan');

powerModel.mean_i_bar = mean(i_bar_real(:), 'omitnan');
powerModel.mean_Theta = mean(Theta_real(:), 'omitnan');

powerModel.P_off = P_off;
powerModel.P0 = P0;
powerModel.P_ant = P_ant;
powerModel.eta_PA = eta_PA;
powerModel.c_MRT = c_MRT;
powerModel.M = M;
powerModel.P_Tx = P_Tx;

end
