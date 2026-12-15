function H = draw_channels_from_geometry_batch(theta0,phi0,sigmaAz,sigmaEl, ...
    Npaths,Mx,My,d_over_lambda)
% Calibration proxy uses fixed Gaussian spreads and Gaussian PAS weights.
% The separate ChannelGen for the service calculation has its own PAS.
[n,B] = size(theta0);
theta0 = theta0(:).';
phi0 = phi0(:).';
Theta = wrap_to_pi_local(theta0 + sigmaAz*randn(Npaths,n*B));
Phi = max(-pi/2,min(pi/2,phi0 + sigmaEl*randn(Npaths,n*B)));
w = PAS_2Dgauss_batch(Theta,Phi,theta0,phi0,max(sigmaAz,eps),max(sigmaEl,eps));
p = w./sum(w,1);
alpha = (randn(Npaths,n*B)+1i*randn(Npaths,n*B))/sqrt(2);
gain = alpha.*sqrt(p);
H = complex(zeros(Mx*My,n*B));
for ell = 1:Npaths
    A = steering_UPA_batch(Mx,My,Theta(ell,:),Phi(ell,:),d_over_lambda);
    H = H + A.*gain(ell,:);
end
H = reshape(H,[Mx*My,n,B]);
end
