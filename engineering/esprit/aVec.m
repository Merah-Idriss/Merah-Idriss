function A = aVec(theta, M, alpha)
%AVEC Steering vectors of a uniform linear array, one direction per row.
%   A = aVec(theta, M, alpha) takes broadside angles in degrees, a sensor
%   count M and the spacing alpha = d/lambda. A scalar theta gives a 1-by-M
%   row, with the first sensor at the origin. To stack columns use A.'.

    validateattributes(theta, {'numeric'}, ...
        {'vector', 'real', 'finite', 'nonempty', '>=', -90, '<=', 90});
    validateattributes(M, {'numeric'}, {'scalar', 'integer', 'positive', 'finite'});
    validateattributes(alpha, {'numeric'}, {'scalar', 'real', 'positive', 'finite'});

    phaseStep = 2*pi*double(alpha) * sind(double(theta(:)));
    A = exp(-1i * phaseStep * (0:double(M)-1));
end
