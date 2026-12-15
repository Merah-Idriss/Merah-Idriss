function y = pa(x, coeff)
%PA Memoryless complex polynomial. Entry k multiplies x.^k.
%   The original model generates harmonics of a complex tone.
    x = x(:);
    y = zeros(size(x));
    for k = 1:numel(coeff)
        if coeff(k) ~= 0
            y = y + coeff(k) * x.^k;
        end
    end
end
