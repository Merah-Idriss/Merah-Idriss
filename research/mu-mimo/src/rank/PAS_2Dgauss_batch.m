function w = PAS_2Dgauss_batch(Theta, Phi, theta0, phi0, sigmaAz, sigmaEl)
%PAS_2DGAUSS_BATCH Evaluate the Gaussian azimuth and elevation power weights in a batch.
dth = wrap_to_pi_local(Theta - theta0);
dph = Phi - phi0;
w = exp(-(dth.^2) / (2*sigmaAz^2) - (dph.^2) / (2*sigmaEl^2));
w = w + 1e-15;
end
