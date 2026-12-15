function [p,mu] = retentionProbabilities(score,kappa,xi)
% RETENTIONPROBABILITIES Calibrate the expected count by bisection.
score = score(:);
assert(~isempty(score) && all(isfinite(score)) && kappa>0 && kappa<=1 && xi>=0);
if kappa==1, p=ones(size(score)); mu=Inf; return; end
% Bounds follow by setting every site to the highest or lowest score.
z = log(kappa/(1-kappa));
lo = z-xi*max(score);
hi = z-xi*min(score);
for k = 1:64
    mu = .5*(lo+hi);
    p = 1./(1+exp(-xi*score-mu));
    if mean(p)>kappa, hi=mu; else, lo=mu; end
end
end
