function x = predistort(u, param)
%PREDISTORT Apply the fitted memory polynomial to a vector of samples.
    x = basis_function(param, u) * param.coeff;
end
