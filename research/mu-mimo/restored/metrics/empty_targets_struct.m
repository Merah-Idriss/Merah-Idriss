function targets = empty_targets_struct(N_BS,N_real)
% Allocate the ragged, per-cell user samples for the seven measured quantities.
names = {'throughput','coverage','coverage_active','coverage_user', ...
    'R_eff','R_eff_active','R_eff_user'};
targets = struct();
for j = 1:numel(names)
    targets.([names{j} '_y_per_real']) = cell(N_BS,N_real);
    targets.([names{j} '_y_per_real_stable_only']) = cell(N_BS,N_real);
end
end
