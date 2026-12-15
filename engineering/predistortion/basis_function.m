function Z = basis_function(param, z)
%BASIS_FUNCTION Memory-polynomial columns z[n-l] |z[n-l]|^(k-1).
%   Missing samples before the start of the record are zero.
    z = z(:);
    N = numel(z);
    L = param.memory_depth;
    Z = zeros(N, param.number_basis_function);
    amplitude = abs(z);
    for k = 1:param.order
        term = z .* amplitude.^(k - 1);
        for lag = 0:min(L - 1, N - 1)
            col = (k - 1) * L + lag + 1;
            Z(1 + lag:N, col) = term(1:N - lag);
        end
    end
end
