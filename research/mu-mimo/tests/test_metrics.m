function test_metrics()
% TEST_METRICS Analytic queue and plotting checks independent of fading.
% With geometric ratio 1/2, Pr(N=1 | N>0)=1/2. A typical present user
% sees state 1 with probability 1/4. All higher states have the rank-2 law.
bs = [0;0;25];
V.C = {1:4};
p = struct('target_percentile',95,'N_Tx',4,'P0',80,'P_off',50, ...
    'P_ant',1,'P_Tx',20,'eta_PA',.4,'c_MRT',.10);
a = struct('N_BS',1,'N_real',1,'n_max',2,'m_max',2,'rankPMF',eye(2));
a.Cyn_per_real = reshape({1e6*[12;8],1e6*[18;2]},1,1,2);
a.Pcovyi_per_real = reshape({[1;.8],[.3;.1]},1,1,2);
fp = struct('pi0_real',.5,'rho_tail_real',.5,'a_n_real',[.5 .25], ...
    'Theta_real',.5,'stableCell_real',true,'cellArea',2e5,'E_n_real',1);
t = PostProcessThroughputPerReal(bs,V,a,fp,p,2e5);
w = ComputePowerConsumptionMRT(a,fp,p);
assert(abs(t.coverage_active-.55)<1e-12 && abs(t.coverage_user-.375)<1e-12);
assert(abs(t.mean_throughput-5e6)<1e-6);
assert(abs(t.raw_sum_R_eff_user-1.875e6)<1e-6);
assert(abs(t.density_R_eff_user_Mbpskm2-9.375)<1e-10);
assert(abs(w.mean_i_bar-.75)<1e-12);
assert(abs(w.sum_P_avg_W-(.5*50+.5*(80+4+50+.4*.75)))<1e-12);
assert(t.percentile_throughput>=2.5e6 && t.percentile_throughput<2.51e6);
assert(abs(mean(t.R_eff_user_y_per_real{1})-t.raw_sum_R_eff_user)>1);
% Verify that the displayed surface leaves sampled values and NaN gaps intact.
x = [0 .4 .7 1];
E = [1 1 1 1;2 3 2 2;1 2 2 NaN];
D = ee_surface_data(x,{'2 x 2','4 x 2','4 x 4'},E);
assert(D.bestEE==3 && D.bestMidx==2 && D.bestEpsilon==.4);
assert(isequaln(D.Z(1:7:end,1:10:end),E));
assert(all(isnan(D.Z(end,22:end))));
assert(max(D.Z(isfinite(D.Z)))<=3);
fprintf('PASS  analytic coverage, throughput, EE denominator and plot coordinates\n');
end
