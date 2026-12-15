function coeff = learning(param, coeff_pa, u)
%LEARNING Preserve the original argument order and return the fitted vector.
    fitted = ILA(u, coeff_pa, param);
    coeff = fitted.coeff;
end
