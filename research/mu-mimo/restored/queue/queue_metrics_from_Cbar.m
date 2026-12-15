function [pi0,a_n,rho_tail,E_n,avg_tp,stableCell] = ...
    queue_metrics_from_Cbar(Cbar_n,lambda_x,Fbar,n_max)
% Head n=1,...,n_max followed by a geometric tail starting at n_max+1.
N_BS = size(Cbar_n,1);
pi0 = zeros(N_BS,1);
a_n = zeros(N_BS,n_max);
rho_tail = inf(N_BS,1);
E_n = inf(N_BS,1);
avg_tp = zeros(N_BS,1);
stableCell = false(N_BS,1);
for b = 1:N_BS
    Cb = Cbar_n(b,1:n_max);
    if any(~isfinite(Cb) | Cb <= 0), continue; end
    offered = lambda_x(b)*Fbar;
    rho_vec = offered ./ Cb;
    a = cumprod(rho_vec);
    rho = rho_vec(end);
    rho_tail(b) = rho;
    a_n(b,:) = a;
    if rho >= 1 || ~isfinite(rho) || any(~isfinite(a)), continue; end
    tailMass = a(end)*rho / max(1-rho,eps);
    pi0(b) = 1 / max(1 + sum(a) + tailMass,eps);
    tailEN = a(end)*rho*(n_max*(1-rho)+1) / max((1-rho)^2,eps);
    E_n(b) = pi0(b)*(sum((1:n_max).*a) + tailEN);
    if isfinite(E_n(b)) && E_n(b)>0
        avg_tp(b) = offered/E_n(b);
        stableCell(b) = true;
    end
end
end
