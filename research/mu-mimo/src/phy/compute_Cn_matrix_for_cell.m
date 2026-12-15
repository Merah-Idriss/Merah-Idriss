function CnMat = compute_Cn_matrix_for_cell(realData, b, Theta_bar, rankPMF, BW_eff, noise_lin, N_BS, n_eval, m_max)
%COMPUTE_CN_MATRIX_FOR_CELL Evaluate service rates for each user (rows) and backlog (columns).
% Combine ranks with the conditional PMF, then average the fading pages.
rankTableN = size(rankPMF, 2);

cellInfo = realData.cellData{b};
if isempty(cellInfo) || cellInfo.U_b == 0
    CnMat = [];
    return;
end

U_b = cellInfo.U_b;
D   = cellInfo.N_group_pages;

idxVec = min(1:n_eval, rankTableN);
W = squeeze(rankPMF(1:m_max, idxVec, b));
if isvector(W)
    W = reshape(W, [m_max, numel(idxVec)]);
end

CnAcc = zeros(U_b, n_eval);

for d = 1:D
    Iext = cellInfo.Iout_campbell + noise_lin;

    for bp = 1:N_BS
        if bp == b, continue; end

        cd_bp = realData.cellData{bp};
        if isempty(cd_bp) || cd_bp.U_b == 0
            continue;
        end

        n_bp = cd_bp.U_b;
        n_idx = min(n_bp, rankTableN);

        Ibp = reshape(cellInfo.Iout_by_bs_rank_pages(:, bp, :, d), [U_b, m_max]);
        wbp = rankPMF(1:m_max, n_idx, bp);

        Iext = Iext + Theta_bar(bp) * (Ibp * wbp);
    end

    Sig   = reshape(cellInfo.signal_rank_pages(:,:,d), [U_b, m_max]);
    Intra = reshape(cellInfo.intra_rank_pages(:,:,d),  [U_b, m_max]);

    den = max(Intra + Iext, eps);
    CyiMat = BW_eff * log2(1 + Sig ./ den);

    weightedC = CyiMat .* reshape(1:m_max, [1, m_max]);
    CnAcc = CnAcc + weightedC * W;
end

CnMat = CnAcc / D;
CnMat = max(real(CnMat), 0);
end
