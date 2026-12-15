function groups = build_all_seeded_group_indices(Zinst,m_max,S_sched,eps2)
% One greedy ordering per tagged user. Its prefixes give all target ranks.
U = size(Zinst,1);
groups = cell(U,m_max);
for seed = 1:U
    selected = false(U,1);
    selected(seed) = true;
    grp = seed;
    worst = Zinst(:,seed);
    for i = 1:m_max
        if numel(grp) < min([i,S_sched,U])
            idx = find(~selected & worst <= eps2);
            if ~isempty(idx)
                [~,j] = min(worst(idx));
                next = idx(j);
                selected(next) = true;
                grp(end+1) = next; %#ok<AGROW>
                worst = max(worst,Zinst(:,next));
            end
        end
        groups{seed,i} = grp;
    end
end
end
