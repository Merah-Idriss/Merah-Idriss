function [Cyn,SINRyi,Pcovyi] = finalize_one_realization( ...
    data,rankPMF,Theta,BW_eff,noise_lin,theta_lin,N_BS,n_max,m_max)
% Per-user rates indexed by queue state and SINR/coverage indexed by rank.
Cyn = cell(N_BS,n_max);
SINRyi = cell(N_BS,m_max);
Pcovyi = cell(N_BS,m_max);
for b = 1:N_BS
    [C,S,P] = compute_rate_sinr_cov_matrix_for_cell(data,b,Theta,rankPMF, ...
        BW_eff,noise_lin,theta_lin,N_BS,n_max,m_max);
    if isempty(C), continue; end
    for n = 1:n_max
        Cyn{b,n} = C(:,n);
    end
    for i = 1:m_max
        SINRyi{b,i} = S(:,i);
        Pcovyi{b,i} = P(:,i);
    end
end
end
