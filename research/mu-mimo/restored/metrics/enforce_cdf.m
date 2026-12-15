function F = enforce_cdf(F)
%ENFORCE_CDF Repair numerical monotonicity before interpolating a probability.
F(~isfinite(F)) = 0;
F = cummax(max(0,min(1,F(:))));
end
