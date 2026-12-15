function Cbar_n = compute_Cbar_one_real_from_precomp(realData, rankPMF, Theta_bar, BW_eff, noise_lin, N_BS, n_eval, m_max)
%COMPUTE_CBAR_ONE_REAL_FROM_PRECOMP Reduce the service-rate matrix to one rate per cell and queue state.
sumInv = zeros(N_BS, n_eval);
count  = zeros(N_BS, n_eval);

if isempty(realData) || isempty(realData.cellData)
    Cbar_n = zeros(N_BS, n_eval);
    return;
end

for b = 1:N_BS
    CnMat = compute_Cn_matrix_for_cell(realData, b, Theta_bar, rankPMF, BW_eff, noise_lin, N_BS, n_eval, m_max);
    if isempty(CnMat)
        continue;
    end

    valid = isfinite(CnMat) & (CnMat > 0);
    invCn = zeros(size(CnMat));
    invCn(valid) = 1 ./ CnMat(valid);

    sumInv(b,:) = sum(invCn, 1);
    count(b,:)  = sum(valid, 1);
end

Cbar_n = zeros(N_BS, n_eval);
mask = count > 0;
Cbar_n(mask) = count(mask) ./ sumInv(mask);
end
