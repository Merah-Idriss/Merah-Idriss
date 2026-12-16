function [anglesDeg, info] = estimate(X, L, alpha)
%ESTIMATE Least-squares ESPRIT for L sources on a uniform linear array.
%   ANGLES = esprit.estimate(X, L, alpha) returns a sorted row in degrees.
%   X is sensors-by-snapshots. The spacing alpha = d/lambda must be in (0,0.5].
%   INFO.projected flags noisy direction cosines outside the visible sector.
%   Neither the source angles nor their waveforms enter the estimator.

    [M, N] = size(X);
    if ~isfloat(X) || ~ismatrix(X) || any(~isfinite(X(:)))
        error('esprit:Snapshots', 'X must be a finite floating-point matrix.');
    end
    if ~isnumeric(L) || ~isscalar(L) || ~isreal(L) || L ~= fix(L) || ...
            L < 1 || L >= M || L > N
        error('esprit:SourceCount', 'Require 1 <= L < sensor count and L <= snapshots.');
    end
    if ~isnumeric(alpha) || ~isscalar(alpha) || ~isreal(alpha) || ...
            ~(alpha > 0 && alpha <= 0.5)
        error('esprit:Spacing', 'Use 0 < d/lambda <= 0.5 for unambiguous sampling.');
    end

    % Form the sample covariance and retain the L strongest eigenmodes.
    R = (X * X') / N;
    [U, D] = eig((R + R') / 2);
    [powers, order] = sort(real(diag(D)), 'descend');
    if powers(L) <= M * eps(max(powers(1), 0))
        error('esprit:Rank', 'The snapshots do not support L independent modes.');
    end
    Es = U(:, order(1:L));

    % The two subarrays share M-2 sensors. Their displacement is one spacing.
    % Solve the least-squares problem directly, without normal equations.
    first = Es(1:end-1, :);
    second = Es(2:end, :);
    if rank(first) < L
        error('esprit:SubarrayRank', 'The first subarray does not span L modes.');
    end
    rotation = first \ second;
    modes = eig(rotation);

    % A positive broadside angle produces a negative inter-sensor phase.
    [rawSine, idx] = sort(-angle(modes) / (2*pi*alpha));
    anglesDeg = asind(max(-1, min(1, rawSine))).';

    if nargout > 1
        info.rawSine = rawSine.';
        info.projected = abs(info.rawSine) > 1 + 16*eps(class(rawSine));
        info.roots = modes(idx).';
        info.eigenvalues = powers;
    end
end
