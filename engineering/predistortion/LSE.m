function theta = LSE(Z, y)
%LSE Fit a postinverse with the original 0.001 quadratic penalty.
%   An augmented system avoids the explicit inverse of Z'*Z. For a
%   single tone many basis columns are nearly linearly dependent.
    penalty = 1e-3;
    n = size(Z, 2);
    if any(~isfinite(Z(:))) || any(~isfinite(y(:)))
        error('DPD:NonfiniteFit', 'Nonfinite values in the postinverse fit.');
    end
    theta = [Z; sqrt(penalty) * eye(n)] \ [y(:); zeros(n, 1)];
end
