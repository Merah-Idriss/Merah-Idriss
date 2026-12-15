function [Theta, Cbar_n, pi0, a_n, rho_tail, E_n, avg_tp, stableCell, converged, iter_count] = ...
    solve_one_realization(precomp_r, rankPMF, BW_eff, noise_lin, Theta_init, lambda_x, Fbar, N_BS, n_max, m_max, params)
%SOLVE_ONE_REALIZATION Iterate the empty-queue probabilities for one fixed set of users.
% Convergence concerns the activity residual. Queue stability is a separate test.

Theta = Theta_init(:);
Theta = min(max(Theta,0),1);

fp_relax = params.fp_relax;
tol      = params.tol;
max_iter = params.max_iter;

converged = false;
iter_count = max_iter;

for it = 1:max_iter
    Cbar_n = compute_Cbar_one_real_from_precomp(precomp_r, rankPMF, Theta, BW_eff, noise_lin, N_BS, n_max, m_max);

    [pi0_new, a_n_new, rho_tail_new, E_n_new, avg_tp_new, stable_new] = ...
        queue_metrics_from_Cbar(Cbar_n, lambda_x, Fbar, n_max);

    Theta_new = 1 - pi0_new;

    err = max(abs(Theta_new - Theta));
    Theta = fp_relax * Theta + (1 - fp_relax) * Theta_new;
    Theta = min(max(Theta,0),1);

    if err <= tol
        converged = true;
        iter_count = it;
        break;
    end
end

% Final recomputation at final Theta
Cbar_n = compute_Cbar_one_real_from_precomp(precomp_r, rankPMF, Theta, BW_eff, noise_lin, N_BS, n_max, m_max);
[pi0, a_n, rho_tail, E_n, avg_tp, stableCell] = ...
    queue_metrics_from_Cbar(Cbar_n, lambda_x, Fbar, n_max);

end
