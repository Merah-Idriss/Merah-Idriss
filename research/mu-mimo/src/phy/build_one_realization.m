function realData = build_one_realization(BS_locs, UE_slice, N_BS, params, Iout_coef_W, halfL, eps2, S_sched, N_group_pages, avgInterfererSeeds)
%BUILD_ONE_REALIZATION Cache channel powers for one user layout, without pooling layouts.
% Remove NaN padding before associating users. Freeze the sampled channel
% pages so activity updates compare the same physical links.

valid = ~isnan(UE_slice(1,:));
UE = UE_slice(:, valid);
N_UE = size(UE,2);

m_max = params.m_max;
N_Tx  = params.N_Tx;
N_MC  = params.N_MC;
P_Tx  = params.P_Tx;
betaPL = params.beta;

if N_UE == 0
    realData = empty_realization_struct(N_BS, m_max, N_group_pages);
    return;
end

Kmu_nlos = -Inf;
Ksig_nlos = 0;

[H, LSF] = ChannelGen( ...
    BS_locs, UE, params.f_c, params.M_H, params.M_V, params.d_H, params.d_V, ...
    N_MC, params.beta, params.sigma_SF, params.dcorr, ...
    Kmu_nlos, Ksig_nlos, params.h_BS, params.h_UT, params.scenario, ...
    params.nlos_mode, params.L_rays, params.ray_weights_mode, params.pas_dist);

[~, serving_BS] = max(LSF, [], 1);
users_idx_cell = arrayfun(@(b) find(serving_BS == b), 1:N_BS, 'UniformOutput', false);

realData = empty_realization_struct(N_BS, m_max, N_group_pages);
realData.UE = UE;
realData.serving_BS = serving_BS;
realData.users_idx_cell = users_idx_cell;

pageIdx = choose_page_indices(N_MC, N_group_pages);

Eh_norm2_cell = cell(N_BS,1);
for b = 1:N_BS
    users = users_idx_cell{b};
    U_b = numel(users);
    if U_b == 0
        Eh_norm2_cell{b} = [];
        continue;
    end
    Hball = reshape(H(:, b, users, :), [N_Tx, U_b, N_MC]);
    Eh = squeeze(mean(sum(abs(Hball).^2, 1), 3));
    Eh_norm2_cell{b} = max(Eh(:), eps);
end

cellData = cell(N_BS,1);
for b = 1:N_BS
    users = users_idx_cell{b};
    U_b   = numel(users);

    cellInfo = struct();
    cellInfo.users = users;
    cellInfo.U_b   = U_b;
    cellInfo.signal_rank_pages = [];
    cellInfo.intra_rank_pages  = [];
    cellInfo.Iout_by_bs_rank_pages = [];
    cellInfo.Iout_campbell = [];
    cellInfo.numRankEval = min(m_max, U_b);
    cellInfo.N_group_pages = N_group_pages;

    if U_b == 0
        cellData{b} = cellInfo;
        continue;
    end

    cellInfo.signal_rank_pages = zeros(U_b, m_max, N_group_pages);
    cellInfo.intra_rank_pages  = zeros(U_b, m_max, N_group_pages);
    cellInfo.Iout_by_bs_rank_pages = zeros(U_b, N_BS, m_max, N_group_pages);
    cellInfo.Iout_campbell = zeros(U_b,1);

    if params.use_campbell_outside && Iout_coef_W > 0
        xUE = UE(1, users);
        yUE = UE(2, users);
        dx  = halfL - abs(xUE) + eps;
        dy  = halfL - abs(yUE) + eps;
        dterm = dx.^(2-betaPL) + dy.^(2-betaPL);
        cellInfo.Iout_campbell = Iout_coef_W * max(dterm(:), 0);
    end

    cellData{b} = cellInfo;
end

for d = 1:N_group_pages
    page = pageIdx(d);
    pageData = cell(N_BS,1);

    for b = 1:N_BS
        users = users_idx_cell{b};
        U_b   = numel(users);

        pd = struct();
        pd.users = users;
        pd.U_b   = U_b;
        pd.Hb_page = [];
        pd.seedGroups = {};
        pd.seedChoice = [];
        pd.Eh_norm2 = [];

        if U_b == 0
            pageData{b} = pd;
            continue;
        end

        Hb_page = reshape(H(:, b, users, page), [N_Tx, U_b]);
        Eh_norm2 = Eh_norm2_cell{b};

        Zinst = pairwise_Z_inst(Hb_page);
        seedGroups = build_all_seeded_group_indices(Zinst, m_max, S_sched, eps2);

        pd.Hb_page = Hb_page;
        pd.seedGroups = seedGroups;
        pd.Eh_norm2 = Eh_norm2;
        pd.seedChoice = randi(U_b);

        pageData{b} = pd;

        cellInfo = cellData{b};
        for uu = 1:U_b
            for i = 1:m_max
                grp = seedGroups{uu, i};
                Wgrp = build_group_beams_page(Hb_page, grp, Eh_norm2);
                [Smean, Imean] = serving_terms_for_seed_beam_page(Hb_page, uu, Wgrp, P_Tx);

                cellInfo.signal_rank_pages(uu, i, d) = Smean;
                cellInfo.intra_rank_pages(uu,  i, d) = Imean;
            end
        end
        cellData{b} = cellInfo;
    end

    for b = 1:N_BS
        users = users_idx_cell{b};
        U_b   = numel(users);
        if U_b == 0
            continue;
        end

        cellInfo = cellData{b};

        for bp = 1:N_BS
            if bp == b, continue; end

            pd_bp = pageData{bp};
            if isempty(pd_bp) || pd_bp.U_b == 0
                continue;
            end

            Hcross = reshape(H(:, bp, users, page), [N_Tx, U_b]);

            for j = 1:m_max
                if avgInterfererSeeds
                    Iacc = zeros(U_b,1);
                    nSeedsUsed = 0;

                    for seedIdx = 1:pd_bp.U_b
                        grp = pd_bp.seedGroups{seedIdx, j};
                        Wint = build_group_beams_page(pd_bp.Hb_page, grp, pd_bp.Eh_norm2);
                        Iacc = Iacc + interference_from_group_page(Hcross, Wint, P_Tx);
                        nSeedsUsed = nSeedsUsed + 1;
                    end

                    if nSeedsUsed > 0
                        cellInfo.Iout_by_bs_rank_pages(:, bp, j, d) = Iacc / nSeedsUsed;
                    end
                else
                    seedIdx = pd_bp.seedChoice;
                    grp = pd_bp.seedGroups{seedIdx, j};
                    Wint = build_group_beams_page(pd_bp.Hb_page, grp, pd_bp.Eh_norm2);
                    cellInfo.Iout_by_bs_rank_pages(:, bp, j, d) = interference_from_group_page(Hcross, Wint, P_Tx);
                end
            end
        end

        cellData{b} = cellInfo;
    end
end

realData.cellData = cellData;
end
