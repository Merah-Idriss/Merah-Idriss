function rmsValue = spread(x, weight, circular)
%SPREAD Power-weighted RMS spread, wrapped about the mean for angles.
%   x and weight have one sample per row and one experiment per column.
    if nargin < 3
        circular = false;
    end
    if any(weight(:) < 0) || any(sum(weight, 1) <= 0)
        error('sc:Weights', 'Weights must be nonnegative with positive total power.');
    end
    w = weight ./ sum(weight, 1);
    if circular
        centre = angle(sum(w .* exp(1i*x), 1));
        residual = angle(exp(1i*(x - centre)));
    else
        residual = x - sum(w .* x, 1);
    end
    rmsValue = sqrt(sum(w .* residual.^2, 1));
end
