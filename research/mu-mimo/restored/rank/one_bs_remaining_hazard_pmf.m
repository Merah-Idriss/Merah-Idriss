function [p,E_I,haz] = one_bs_remaining_hazard_pmf(b,BS_locs,sampler,nmax,m, ...
    hBS,hUE,sigmaAz,sigmaEl,Npaths,Mx,My,d_over_lambda,t0,Ncal,block)
% For each n, draw n actual contenders in each of Ncal trials. No redraw
% of the remaining set between consecutive admissions of a single trial.
if isempty(sampler), error('Missing polygon for BS %d.',b); end
p = zeros(m,nmax);
haz = nan(max(m-1,1),nmax);
for n = 1:nmax
    L = min(n,m);
    if L==1 || t0==0
        p(1,n) = 1;
        if L>1, haz(1,n) = 0; end
        continue;
    elseif t0>=1
        p(L,n) = 1;
        haz(1:L-1,n) = 1;
        continue;
    end
    reached = zeros(L,1);
    for first = 1:block:Ncal
        B = min(block,Ncal-first+1);
        xy = sample_polygon_points(sampler,n*B);
        dx = reshape(xy(:,1)-BS_locs(1,b),n,B);
        dy = reshape(xy(:,2)-BS_locs(2,b),n,B);
        theta0 = atan2(dy,dx);
        phi0 = atan2(hUE-hBS,max(hypot(dx,dy),eps));
        H = draw_channels_from_geometry_batch(theta0,phi0,sigmaAz,sigmaEl, ...
            Npaths,Mx,My,d_over_lambda);
        % H(:,u,j) corresponds to user u in trial j.
        for j = 1:B
            Z = pairwise_Z_inst(H(:,:,j));
            worst = Z(:,1);
            worst(1) = Inf;
            k = 1;
            while k<L
                [score,u] = min(worst);
                if score > t0, break; end
                worst = max(worst,Z(:,u));
                worst(u) = Inf;
                k = k+1;
            end
            reached(1:k) = reached(1:k)+1;
        end
    end
    surv = zeros(L,1);
    surv(1) = 1;
    for k = 1:L-1
        if reached(k)>0
            haz(k,n) = reached(k+1)/reached(k);
            surv(k+1) = surv(k)*haz(k,n);
        end
    end
    p(1:L,n) = [surv(1:end-1)-surv(2:end);surv(end)];
    p(:,n) = max(p(:,n),0)/sum(max(p(:,n),0));
end
E_I = (1:m)*p;
end
