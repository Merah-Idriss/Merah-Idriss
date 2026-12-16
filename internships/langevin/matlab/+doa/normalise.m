function unit = normalise(field)
%NORMALISE Scale each frequency signature to unit Euclidean norm.
    magnitude = sqrt(sum(abs(field).^2, 1));
    if any(~isfinite(magnitude) | magnitude == 0)
        error('doa:Signature', 'Each column must have finite, nonzero energy.');
    end
    unit = field ./ magnitude;
end
