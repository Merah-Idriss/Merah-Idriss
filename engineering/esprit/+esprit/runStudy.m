function [out, trials] = runStudy(cfg)
%RUNSTUDY Estimate per-angle accuracy over the configured SNR grid.
%   OUT = esprit.runStudy(CFG) returns one row per SNR, with columns in
%   ascending true-angle order. OUT.cfg records the exact parameters used.
%   [OUT, TRIALS] also returns trial-by-source-by-SNR estimates and flags.
%   The caller's random state is restored, even if a simulation fails.

    if nargin == 0
        cfg = esprit.config();
    end
    model = esprit.prepare(cfg);
    cfg = model.cfg;
    oldState = rng;
    restoreState = onCleanup(@() rng(oldState)); %#ok<NASGU>
    rng(cfg.seed, 'twister');

    K = numel(cfg.snrDb);
    L = model.numSources;
    T = cfg.numTrials;
    out.cfg = cfg;
    out.rmseDeg = zeros(K, L);
    out.successProbability = zeros(K, L);
    out.projectionRate = zeros(K, L);
    out.jointSuccessProbability = zeros(K, 1);
    if nargout > 1
        trials.anglesDeg = zeros(T, L, K);
        trials.projected = false(T, L, K);
    end

    estimates = zeros(T, L);
    projected = false(T, L);
    for k = 1:K
        for t = 1:T
            X = esprit.simulateFrame(model, cfg.snrDb(k));
            [estimates(t, :), diagnostic] = esprit.estimate(X, L, cfg.spacingLambda);
            projected(t, :) = diagnostic.projected;
        end

        % Both vectors are sorted. A root outside the physical sector is
        % counted as a miss, while its projected angle contributes to RMSE.
        errorsDeg = estimates - cfg.anglesDeg;
        hit = (abs(errorsDeg) <= cfg.toleranceDeg) & ~projected;
        out.rmseDeg(k, :) = sqrt(mean(errorsDeg.^2, 1));
        out.successProbability(k, :) = mean(hit, 1);
        out.projectionRate(k, :) = mean(projected, 1);
        out.jointSuccessProbability(k) = mean(all(hit, 2));
        if nargout > 1
            trials.anglesDeg(:, :, k) = estimates;
            trials.projected(:, :, k) = projected;
        end
    end
end
