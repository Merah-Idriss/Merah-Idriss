function rankModel = BuildRankPMF(BS_locs,Vinner,params)
% BUILDRANKPMF Remaining-set continuation probabilities for greedy scheduling.
% Restored from the unpooled interface and hazard algorithm in the discussion.
N_BS = min(size(BS_locs,2),size(Vinner.XY,1));
nmax = params.n_max;
m = params.m_max;
Mx = params.M_H;
My = params.M_V;
d_over_lambda = params.d_H/(3e8/params.f_c);
epsilon = params.eps_greedy;
t0 = epsilon^2;
Npaths = get_option(params,'L_rays',40);
ASA = get_option(params,'ASA_deg_nlos',40);
ZSA = get_option(params,'ZSA_deg_nlos',20);
Ncal = get_option(params,'N_hazardCal',600);
block = get_option(params,'hazardCalBlock',64);
useParallel = get_option(params,'useParforInside',false);
if ~isfield(params,'useParforInside') && exist('gcp','file')==2
    useParallel = ~isempty(gcp('nocreate'));
end
assert(epsilon>=0 && epsilon<=1 && Ncal>=1 && block>=1 && m>=1 && nmax>=1, ...
    'Check epsilon, calibration size and rank/state limits.');
samplers = cell(N_BS,1);
for b = 1:N_BS
    ids = Vinner.C{b};
    if numel(ids)>=3 && all(isfinite(ids))
        samplers{b} = prepare_polygon_sampler(Vinner.V(ids,:));
    end
end
% Keep m rows even when the array limits the number of simultaneous streams.
cap = min([m, Mx*My, get_option(params,'S_sched',m)]);
args = {nmax,cap,params.h_BS,params.h_UT,ASA*pi/180,ZSA*pi/180, ...
    Npaths,Mx,My,d_over_lambda,t0,Ncal,block};
p = cell(N_BS,1);
E = cell(N_BS,1);
H = cell(N_BS,1);
if useParallel
    parfor b = 1:N_BS
        [p{b},E{b},H{b}] = one_bs_remaining_hazard_pmf(b,BS_locs,samplers{b},args{:});
    end
else
    for b = 1:N_BS
        [p{b},E{b},H{b}] = one_bs_remaining_hazard_pmf(b,BS_locs,samplers{b},args{:});
    end
end
P = zeros(m,nmax,N_BS);
EI = zeros(N_BS,nmax);
haz = nan(max(m-1,1),nmax,N_BS);
for b = 1:N_BS
    P(1:cap,:,b) = p{b};
    EI(b,:) = E{b};
    haz(1:size(H{b},1),:,b) = H{b};
end
rankModel.proxy_name = 'remaining_hazard_argmin_only';
rankModel.scheduler = 'argmin_admissible_thresholded';
rankModel.hazard_type = 'remaining_set';
rankModel.epsilon = epsilon;
rankModel.t0 = t0;
rankModel.M = Mx*My;
rankModel.m_max = m;
rankModel.n_max = nmax;
rankModel.S_sched = cap;
rankModel.p_hazard = P;
rankModel.E_I_hazard = EI;
rankModel.hazard_mean = haz;
% These names are compatibility aliases of the same PMF.
rankModel.p_corr = P;
rankModel.p_naive = P;
rankModel.p_mc = P;
rankModel.E_I_corr = EI;
rankModel.E_I_naive = EI;
rankModel.E_I_mc = EI;
rankModel.bar_q = nan(N_BS,1);
rankModel.Meff_mean = nan(N_BS,1);
rankModel.alpha_corr = [];
rankModel.alpha_naive = [];
rankModel.ASA_deg_nlos = ASA;
rankModel.ZSA_deg_nlos = ZSA;
rankModel.N_hazardCal = Ncal;
rankModel.hazardCalBlock = block;
end

function v = get_option(s,key,fallback)
v = fallback;
if isfield(s,key) && ~isempty(s.(key)), v = s.(key); end
end
