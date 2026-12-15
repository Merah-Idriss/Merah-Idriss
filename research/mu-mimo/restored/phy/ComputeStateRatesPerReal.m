function rateModel = ComputeStateRatesPerReal(BS_locs,UE_locs_all,Vinner,Vexp,rankModel,params,S_inner)
% COMPUTESTATERATESPERREAL Build one set of page powers per UE realization.
% Restored multi-realization interface. Reuses the archived build_one_realization.
N_real = size(UE_locs_all,3);
N_BS = min(size(BS_locs,2),size(Vinner.XY,1));
if size(BS_locs,2) ~= size(Vinner.XY,1)
    warning('MUMIMO:Cells','Using the first %d matching BSs and cells.',N_BS);
    BS_locs = BS_locs(:,1:N_BS);
end
if numel(Vinner.C)<N_BS || ~isfinite(S_inner) || S_inner<=0
    error('MUMIMO:Geometry','Check clipped cells and union area.');
end

n_max = params.n_max;
m_max = params.m_max;
BW_eff = params.BW;
noise_lin = 10^((params.noise_dBm-30)/10);
S_sched = min(m_max,option(params,'S_sched',m_max));
eps2 = params.eps_greedy^2;
pages = min(params.N_MC,option(params,'N_group_pages',8));
averageSeeds = logical(option(params,'avgInterfererSeeds',false));
parallel = logical(option(params,'useParforInside',true));
if pages<1 || pages~=floor(pages), error('N_group_pages must be a positive integer.'); end
mode = lower(strtrim(option(params,'rank_proxy_mode','hazard')));
switch mode
    case {'corr','corrected'}
        rankPMF = rankModel.p_corr;
    case 'naive'
        rankPMF = rankModel.p_naive;
    case 'mc'
        rankPMF = rankModel.p_mc;
    case 'hazard'
        rankPMF = rankModel.p_hazard;
    otherwise
        error('Unknown rank PMF mode "%s".',mode);
end
if size(rankPMF,1) < m_max || size(rankPMF,3) < N_BS || isempty(rankPMF)
    error('Rank PMF must be indexed by rank, state and BS.');
end
% Sanitize each realization separately, keeping NaN padding and page order.
DeltaS_small = cell_arrival_rates_from_voronoi(Vinner,1,N_BS);
for r = 1:N_real
    U = UE_locs_all(:,:,r);
    valid = all(isfinite(U),1);
    x = U(1,valid);
    y = U(2,valid);
    if isempty(x), continue; end
    if isfield(Vinner,'Union') && ~isempty(Vinner.Union)
        inside = isinterior(Vinner.Union,x,y);
    else
        inside = false(size(x));
        for b = 1:N_BS
            if DeltaS_small(b)<=0, continue; end
            poly = Vinner.V(Vinner.C{b},:);
            inside = inside | inpolygon(x,y,poly(:,1),poly(:,2));
        end
    end
    valid(valid) = inside(:).';
    UE_locs_all(:,~valid,r) = NaN;
end
if isempty(Vexp)
    corrFull = ones(N_BS,1);
    areasSp = DeltaS_small;
    areasS = DeltaS_small;
else
    [corrFull,areasSp,areasS] = corrfactor(Vexp,Vinner,'Tol',1e-9,'WarnOnMissing',false);
end
% The Campbell coefficient uses the 32 dB reference in the batched model.
Iout_coef_W = 0;
halfL = params.L/2;
if params.use_campbell_outside
    betaPL = params.beta;
    if betaPL<=2, error('Campbell integral requires beta > 2.'); end
    Aref = 10^(-(20*log10(params.f_c/1e9)+32)/10);
    ES2 = exp(2*((log(10)/10)*params.sigma_SF)^2);
    Cbeta = sqrt(pi)/(betaPL-2)*gamma((betaPL-1)/2)/gamma(betaPL/2);
    Iout_coef_W = params.lambda_BS*params.P_Tx*(10^(params.G_dBi/10))^2 ...
        *Cbeta*ES2*Aref/(params.M_H*params.M_V)^(1/(betaPL-1));
end

precomp = cell(N_real,1);
if parallel
    parfor r = 1:N_real
        precomp{r} = build_one_realization(BS_locs,UE_locs_all(:,:,r),N_BS,params, ...
            Iout_coef_W,halfL,eps2,S_sched,pages,averageSeeds);
    end
else
    for r = 1:N_real
        precomp{r} = build_one_realization(BS_locs,UE_locs_all(:,:,r),N_BS,params, ...
            Iout_coef_W,halfL,eps2,S_sched,pages,averageSeeds);
    end
end
Cinit = [];
Cmean = [];
if option(params,'compute_initial_Cbar',false)
    Cinit = zeros(N_BS,n_max,N_real);
    for r = 1:N_real
        Cinit(:,:,r) = compute_Cbar_one_real_from_precomp(precomp{r},rankPMF, ...
            ones(N_BS,1),BW_eff,noise_lin,N_BS,n_max,m_max);
    end
    Cmean = mean(Cinit,3,'omitnan');
end
rateModel.precomp = precomp;
rateModel.rankPMF = rankPMF;
rateModel.rankModelType = mode;
rateModel.BW_eff = BW_eff;
rateModel.noise_lin = noise_lin;
rateModel.N_BS = N_BS;
rateModel.N_real = N_real;
rateModel.n_max = n_max;
rateModel.m_max = m_max;
rateModel.S_sched = S_sched;
rateModel.eps2_sched = eps2;
rateModel.N_group_pages = pages;
rateModel.avgInterfererSeeds = averageSeeds;
rateModel.DeltaS_small = DeltaS_small;
rateModel.corrFull = corrFull;
rateModel.areasSp = areasSp;
rateModel.areasS = areasS;
rateModel.Cbar_n_init_real = Cinit;
rateModel.Cbar_n_init_mean_over_real = Cmean;
end

function v = option(p,name,fallback)
v = fallback;
if isfield(p,name) && ~isempty(p.(name)), v = p.(name); end
end
