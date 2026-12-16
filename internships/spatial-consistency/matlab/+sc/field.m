function z = field(xyM, correlationM, count)
%FIELD Unit-variance Gaussian approximation by a 2-D sum of sinusoids.
%   Each row is an independent field, evaluated jointly at all 2-by-T
%   locations. A single bank of waves is shared by the entire trajectory.
    validateattributes(xyM, {'double'}, {'real','finite','2d','nrows',2,'nonempty'});
    validateattributes(correlationM, {'double'}, {'real','vector','positive','finite'});
    validateattributes(count, {'double'}, {'integer','positive','scalar','finite'});
    z = zeros(numel(correlationM), size(xyM, 2));
    for n = 1:numel(correlationM)
        % Radial inverse CDF for the exponential spatial correlation kernel.
        radius = sqrt(rand(count, 1).^(-2) - 1) / correlationM(n);
        angleRad = 2*pi*rand(count, 1);
        wave = radius .* [cos(angleRad), sin(angleRad)];
        phase = 2*pi*rand(count, 1);
        for first = 1:256:size(xyM, 2)
            idx = first:min(first + 255, size(xyM, 2));
            z(n, idx) = sqrt(2/count) * sum(cos(wave*xyM(:, idx) + phase), 1);
        end
    end
end
