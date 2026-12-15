function realData = empty_realization_struct(N_BS,m_max,N_group_pages)
% Keep the same fields when no UE survives the window filter.
realData.UE = zeros(3,0);
realData.serving_BS = zeros(1,0);
realData.users_idx_cell = cell(1,N_BS);
realData.cellData = cell(N_BS,1);
for b = 1:N_BS
    realData.cellData{b} = struct('U_b',0,'users',[],'numRankEval',0, ...
        'N_group_pages',N_group_pages,'signal_rank_pages',zeros(0,m_max,N_group_pages), ...
        'intra_rank_pages',zeros(0,m_max,N_group_pages), ...
        'Iout_by_bs_rank_pages',zeros(0,N_BS,m_max,N_group_pages),'Iout_campbell',[]);
end
end
