function test_unpooled()
% TEST_UNPOOLED Deterministic two-cell fixtures, no pool or site generation.
% Run setup_project first. No figures or research output files are written.
initial = rng;
restore = onCleanup(@() rng(initial)); %#ok<NASGU>
rng(23);
[bs,U,V,p] = fixture();
S = 2e4;
% Geometric tail against the constant-rate M/M/1 solution.
[pi0,a,rho,EN,T,st] = queue_metrics_from_Cbar(4*ones(2,4),[1;5],1,4);
assert(abs(pi0(1)-.75)<1e-12 && abs(EN(1)-1/3)<1e-12);
assert(abs(T(1)-3)<1e-12 && abs(a(1,end)-1/256)<1e-12);
assert(st(1) && ~st(2) && rho(2)>1 && isinf(EN(2)));
% Rank must obey the scheduling cap and the queue state.
for e = [0 .4 1]
    p.eps_greedy = e;
    rank = BuildRankPMF(bs,V,p);
    mass = sum(rank.p_hazard,1);
    assert(max(abs(mass(:)-1))<1e-12 && all(rank.p_hazard(:)>=0));
    for n = 1:p.n_max
        outside = rank.p_hazard(min(n,p.S_sched)+1:end,n,:);
        assert(~any(outside(:)));
    end
    if e==0, assert(all(rank.E_I_corr(:)==1)); end
    if e==1, assert(isequal(rank.E_I_corr(1,:),[1 2 2 2])); end
end
g = build_all_seeded_group_indices([0 .05 .1;.05 0 .99;.1 .99 0],3,3,.2);
assert(isequal(g{1,3},[1 2]));
% A finite-ray channel with a singleton dimension, also used by the drivers.
[H,LSF] = ChannelGen(bs(:,1),U(:,1,1),p.f_c,2,2,p.d_H,p.d_V,3,p.beta, ...
    0,p.dcorr,-Inf,0,p.h_BS,p.h_UT,'uma-los','finite-ray',4,'pdf','laplacian');
assert(isequal(size(H),[4 1 1 3]) && isscalar(LSF) && LSF>0);
assert(all(isfinite(H(:))) && any(abs(H(:))>0));
% Make the two UE realizations intentionally different. The third is empty.
p.eps_greedy = .4;
rank = BuildRankPMF(bs,V,p);
rates = ComputeStateRatesPerReal(bs,U,V,V,rank,p,S);
assert(rates.N_real==3 && numel(rates.precomp)==3);
assert(isequal(rates.precomp{1}.UE,U(:,1:4,1)));
assert(isequal(rates.precomp{2}.UE,U(:,1:3,2)));
assert(isempty(rates.precomp{3}.UE));
assert(all(abs(rates.corrFull-1)<1e-12));
fp = SolveActivityFixedPointPerReal(rates,bs,V,p);
assert(all(fp.converged_real) && all(all(fp.stableCell_real(:,1:2))));
assert(~any(fp.stableCell_real(:,3)));
assert(all(fp.Theta_real(:)>=0 & fp.Theta_real(:)<=1));
rates = FinalizeRatesPerReal(rates,fp,p);
for r = 1:2
    for b = 1:2
        C = cat(2,rates.Cyn_per_real{b,r,:});
        expected = size(C,1)./sum(1./C,1);
        assert(max(abs(expected-fp.Cbar_n_real(b,:,r))./expected)<1e-10);
        P = cat(2,rates.Pcovyi_per_real{b,r,:});
        assert(all(P(:)>=0 & P(:)<=1));
    end
end
t = PostProcessThroughputPerReal(bs,V,rates,fp,p,S);
w = ComputePowerConsumptionMRT(rates,fp,p);
assert(t.mean_throughput>0 && isfinite(t.mean_throughput));
assert(all(diff(t.network_cdf(:,2))>=0));
assert(abs(t.network_cdf(end,2)-1)<1e-12);
assert(isequaln(t.coverage_user,t.coverage));
assert(isnan(w.sum_P_avg_stable_only_per_real_W(3)));
expected = p.P0 + p.P_ant*p.N_Tx + p.P_Tx/p.eta_PA + p.c_MRT*p.N_Tx*w.i_bar_real;
assert(max(abs(w.P_on_real_W(:)-expected(:)))<1e-10);
assert(abs(t.density_R_eff_active_Mbpskm2-t.raw_sum_R_eff_active/S)<1e-10);
assert(all(isfinite([t.coverage t.coverage_active t.coverage_user])));
% One unstable BS. Half the area is stable. The overall denominator keeps both cells.
fp2 = fp;
fp2.stableCell_real(2,:) = false;
t2 = PostProcessThroughputPerReal(bs,V,rates,fp2,p,S);
assert(abs(t2.mean_throughput_stable_only-2*t2.mean_throughput)<1e-6);
assert(abs(t2.raw_sum_R_eff_user_stable_only-t2.raw_sum_R_eff_user)<1e-6);
assert(abs(t2.sum_R_eff_active_stable_only_density*2e6-t2.raw_sum_R_eff_active)<1e-6);
assert(abs(t2.coverage_active_stable_only-2*t2.coverage_active)<1e-12);
[v,i,j] = findBestFinite([NaN 2; 3 Inf]);
assert(v==3 && i==2 && j==1);
[v,i,j] = findBestFinite([NaN Inf]);
assert(all(isnan([v i j])));
fprintf('PASS  unpooled PHY, rank, queue, coverage, throughput, power and EE selection\n');
end

function [bs,U,V,p] = fixture()
bs = [-50 50;0 0;25 25];
V.XY = bs(1:2,:).';
V.V = [-100 -50;0 -50;0 50;-100 50;100 -50;100 50];
V.C = {[1 2 3 4];[2 5 6 3]};
U = nan(3,5,3);
U(:,:,1) = [-55 -46 48 53 130;1 5 -2 0 0;1 1 1 1 1];
U(:,1:3,2) = [-47 45 60;0 -8 3;1 1 1];
p = struct('N_real',3,'N_MC',4,'N_group_pages',3,'m_max',3,'n_max',4, ...
    'M_H',2,'M_V',2,'N_Tx',4,'S_sched',2,'eps_greedy',.4, ...
    'N_hazardCal',9,'hazardCalBlock',4,'L_rays',4,'f_c',3.5e9, ...
    'h_BS',25,'h_UT',1.5,'sigma_SF',0,'dcorr',10,'beta',3,'G_dBi',0, ...
    'L',200,'lambda_BS',4.93e-6,'lambda_d',1e-6,'mu_d',1e6,'BW',90e6, ...
    'P_Tx',20,'P_off',50,'P0',80,'eta_PA',.39,'P_ant',1,'c_MRT',.10, ...
    'max_iter',100,'tol',1e-6,'fp_relax',.3,'Theta_init',[], ...
    'scenario','umi','nlos_mode','finite-ray','ray_weights_mode','pdf', ...
    'pas_dist','laplacian','rank_proxy_mode','hazard','useParforInside',false, ...
    'avgInterfererSeeds',false,'use_campbell_outside',true, ...
    'compute_initial_Cbar',true,'theta_dB_th',-6.7,'target_percentile',95, ...
    'ASA_deg_nlos',55,'ZSA_deg_nlos',8);
p.d_H = .5*3e8/p.f_c;
p.d_V = p.d_H;
p.noise_dBm = -174+10*log10(p.BW);
end
