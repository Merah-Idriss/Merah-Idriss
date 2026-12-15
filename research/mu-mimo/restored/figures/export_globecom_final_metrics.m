function T = export_globecom_final_metrics(s,outDir)
% EXPORT_GLOBECOM_FINAL_METRICS Four series from the single epsilon run.
% The two multiplications reproduce the paper figure convention.
if nargin<2, outDir = fullfile(fileparts(which('setup_project')),'results','eps'); end
if ~exist(outDir,'dir'), mkdir(outDir); end
N_BS = size(s.BS_locs,2);
epsilon = s.epsilon_vec(:);
EE_active_overall_MbitJ = s.EE_active_MbitJ(:);
sum_Reff_active_stable_Mbps = N_BS*s.sumREffActiveStable_Mbps(:);
mean_Pcov_user_stable = s.meanCoverageUserStable(:);
sum_Cbar_stable_Mbps = N_BS*s.meanTpStable_Mbps(:);
if numel(EE_active_overall_MbitJ) ~= numel(epsilon)
    error('Supply the single-density, single-array threshold sweep.');
end
T = table(epsilon,EE_active_overall_MbitJ,sum_Reff_active_stable_Mbps, ...
    mean_Pcov_user_stable,sum_Cbar_stable_Mbps);
T_EE_active_overall = T(:,[1 2]);
T_sumREff_active_stable = T(:,[1 3]);
T_Pcov_user_stable = T(:,[1 4]);
T_sumCbar_stable = T(:,[1 5]);
writetable(T,fullfile(outDir,'globecom_final_metrics.csv'));
writetable(T_EE_active_overall,fullfile(outDir,'T_EE_active_overall.csv'));
writetable(T_sumREff_active_stable,fullfile(outDir,'T_sumREff_active_stable.csv'));
writetable(T_Pcov_user_stable,fullfile(outDir,'T_Pcov_user_stable.csv'));
writetable(T_sumCbar_stable,fullfile(outDir,'T_sumCbar_stable.csv'));
save(fullfile(outDir,'globecom_final_metrics.mat'),'T','N_BS','epsilon', ...
    'EE_active_overall_MbitJ','sum_Reff_active_stable_Mbps', ...
    'mean_Pcov_user_stable','sum_Cbar_stable_Mbps', ...
    'T_EE_active_overall','T_sumREff_active_stable','T_Pcov_user_stable','T_sumCbar_stable');
end
