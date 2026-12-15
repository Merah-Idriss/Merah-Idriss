function targets = PostProcessThroughputPerReal(BS_locs,Vinner,rateModel,fpRealModel,params,S_inner)
% POSTPROCESSTHROUGHPUTPERREAL Per-realization queue and coverage metrics.
% All rates in bit/s except fields explicitly in Mbps and sum_R_eff*_density.
% Stable-only averages use stable area. Raw sums use no area weights.
B = rateModel.N_BS;
R = rateModel.N_real;
N = rateModel.n_max;
m = rateModel.m_max;
if B>size(BS_locs,2) || B>numel(Vinner.C) || ~isfinite(S_inner) || S_inner<=0
    error('Inconsistent serving cells or union area.');
end
area = fpRealModel.cellArea(:);
stable = logical(fpRealModel.stableCell_real);
targets = empty_targets_struct(B,R);
targets.stable_mask_real = stable;
targets.stable_area_fraction_per_real = (area.'*double(stable))/S_inner;
targets.stable_area_fraction = mean(targets.stable_area_fraction_per_real,'omitnan');
q = 1-params.target_percentile/100;
names = {'throughput','coverage','coverage_active','coverage_user', ...
         'R_eff','R_eff_active','R_eff_user'};
means = nan(B,R,numel(names));
maxTP = 0;
maxR = 0;
idx = min(1:N,size(rateModel.rankPMF,2));
for b = 1:B
    W = reshape(rateModel.rankPMF(1:m,idx,b),[m,N]);
    for r = 1:R
        if isempty(rateModel.Cyn_per_real{b,r,N}), continue; end
        C = cat(2,rateModel.Cyn_per_real{b,r,:});
        Pi = cat(2,rateModel.Pcovyi_per_real{b,r,:});
        pi0 = fpRealModel.pi0_real(b,r);
        rho = fpRealModel.rho_tail_real(b,r);
        EN = fpRealModel.E_n_real(b,r);
        if ~stable(b,r) || ~isfinite(EN) || EN<=0 || ~isfinite(pi0) || ...
                pi0<=0 || ~isfinite(rho) || rho>=1
            tp = zeros(size(C,1),1);
            active = tp;
            user = tp;
        else
            a = reshape(fpRealModel.a_n_real(b,:,r),1,N);
            tail = a(end)*rho/max(1-rho,eps);
            tp = (pi0/EN)*(C*a.'+tail*C(:,end));
            covState = Pi*W;
            w = (pi0/EN)*((1:N).*a);
            tailUser = (pi0/EN)*a(end)*rho*(N*(1-rho)+1)/max((1-rho)^2,eps);
            user = covState*w.' + tailUser*covState(:,end);
            if 1-pi0>eps
                active = pi0*(covState*a.' + tail*covState(:,end))/(1-pi0);
            else
                active = zeros(size(tp));
            end
            active = min(1,max(0,real(active)));
            user = min(1,max(0,real(user)));
            tp = max(0,real(tp));
        end
        % Preserve the original user-weighted coverage alongside its explicit alias.
        original = user;
        v = {tp,original,active,user,tp.*original,tp.*active,tp.*user};
        for j = 1:numel(v)
            field = [names{j} '_y_per_real'];
            targets.(field){b,r} = v{j};
            if stable(b,r)
                targets.([field '_stable_only']){b,r} = v{j};
            end
            if j<=4
                means(b,r,j) = mean(v{j},'omitnan');
            else
                % Cell reporting multiplies cell means. CDF samples use pointwise products.
                means(b,r,j) = means(b,r,1)*means(b,r,j-3);
            end
        end
        maxTP = max(maxTP,max(tp));
        maxR = max([maxR; v{5}; v{6}; v{7}]);
    end
end
% A nonzero upper edge keeps the bins valid even when every throughput is zero.
xTP = linspace(0,max(1.05*maxTP,eps),4000).';
xR = linspace(0,max(1.05*maxR,eps),4000).';
targets.cdf_grid_bps = xTP;
targets.cdf_grid_Mbps = xTP/1e6;
targets.R_eff_cdf_grid_bps = xR;
targets.R_eff_cdf_grid_Mbps = xR/1e6;

for stableOnly = 0:1
    suffix = '';
    if stableOnly, suffix = '_stable_only'; end
    for j = 1:numel(names)
        tag = names{j};
        key = [tag suffix];
        A = means(:,:,j);
        if stableOnly, A(~stable) = NaN; end
        targets.(['per_bs_mean_' key]) = mean(A,2,'omitnan');
        targets.(['per_bs_mean_' tag '_per_real' suffix]) = A;
        % Use the same cell weights for this metric's CDF and spatial mean.
        avg = nan(1,R);
        raw = nan(1,R);
        weighted = nan(1,R);
        curves = cell(R,1);
        isRate = (j==1 || j>=5);
        if j==1
            x = xTP;
            cdfName = ['network_cdf' suffix];
            byCell = cell(B,R);
        elseif j>=5
            x = xR;
            cdfName = ['network_cdf_' key];
        end
        if isRate, samples = targets.([tag '_y_per_real' suffix]); end
        for r = 1:R
            ok = isfinite(A(:,r)) & isfinite(area) & area>0;
            if ~any(ok), continue; end
            denom = S_inner;
            if stableOnly, denom = sum(area(ok)); end
            raw(r) = sum(A(ok,r));
            total = sum(area(ok).*A(ok,r));
            weighted(r) = total/S_inner;
            avg(r) = total/denom;
            if isRate
                F = zeros(size(x));
                for b = find(ok).'
                    Fb = empirical_cdf_on_grid_fast(samples{b,r},x);
                    if isempty(Fb), continue; end
                    F = F + (area(b)/denom)*Fb;
                    if j==1, byCell{b,r} = [x Fb]; end
                end
                curves{r} = [x enforce_cdf(F)];
            end
        end
        if isRate
            targets.(['mean_' key]) = mean(avg,'omitnan');
            targets.(['mean_' key '_per_real']) = avg;
            targets.(cdfName) = average_cdf_cells(curves);
            targets.([cdfName '_per_real']) = curves;
            cdf = targets.(cdfName);
            value = NaN;
            if ~isempty(cdf), value = inverse_cdf_fast(cdf(:,1),cdf(:,2),q); end
            targets.(['percentile_' key]) = value;
            if j==1
                targets.(['per_bs_cdf_per_real' suffix]) = byCell;
                perBS = cell(B,1);
                for b = 1:B, perBS{b} = average_cdf_cells(byCell(b,:)); end
                targets.(['per_bs_cdf' suffix]) = perBS;
            else
                targets = add_sums(targets,key,raw,weighted,S_inner);
            end
        else
            targets.(key) = mean(avg,'omitnan');
            targets.([tag '_per_real' suffix]) = avg;
        end
    end
end
end

function t = add_sums(t,key,raw,weighted,S)
rawMean = mean(raw,'omitnan');
areaMean = mean(weighted,'omitnan');
t.(['area_weighted_' key]) = areaMean;
t.(['area_weighted_' key '_per_real']) = weighted;
t.(['area_weighted_' key '_Mbps']) = areaMean/1e6;
t.(['raw_sum_' key]) = rawMean;
t.(['raw_sum_' key '_per_real']) = raw;
t.(['raw_sum_' key '_Mbps']) = rawMean/1e6;
t.(['density_' key '_Mbpskm2']) = (rawMean/1e6)/(S/1e6);
t.(['density_' key '_Mbpskm2_per_real']) = (raw/1e6)/(S/1e6);
% Legacy name consumed by the three main scripts. Units here are Mbps.
t.(['sum_' key '_density']) = areaMean/1e6;
t.(['sum_' key '_density_per_real']) = weighted/1e6;
end
