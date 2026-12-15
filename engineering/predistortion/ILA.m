function [param, history] = ILA(u, pa_coeff, param)
%ILA Train a digital predistorter by indirect learning.
%   [param, history] = ILA(u, pa_coeff, p(7,3,200,0.99))
%   [param, history] = ILA() uses the archived script settings.
%   u is the desired complex output. The postinverse maps the measured
%   PA output y back to its drive x. Its coefficients update the DPD.
%   history.outputNMSEdB includes the initial point at iteration zero.

    if nargin == 0
        [u, pa_coeff, param] = dpd_case('script');
    elseif nargin ~= 3
        error('DPD:Arguments', 'Use ILA() or ILA(u, pa_coeff, param).');
    end
    validateattributes(u, {'numeric'}, {'vector','finite','nonempty'}, 'ILA', 'u');
    validateattributes(pa_coeff, {'numeric'}, ...
        {'vector','finite','nonempty'}, 'ILA', 'pa_coeff');
    u = double(u(:));
    pa_coeff = double(pa_coeff(:));
    if ~any(u) || ~any(pa_coeff)
        error('DPD:NoSignal', 'Training requires a nonzero input and a nonzero PA.');
    end
    if ~isequal(size(param.coeff), [param.order * param.memory_depth, 1])
        error('DPD:Coefficients', 'Use a column vector with order times depth entries.');
    end

    % Only the feedback basis changes with each update.
    U = basis_function(param, u);
    mu = param.learning_rate;
    history.iteration = (0:param.nIterations).';
    history.outputNMSEdB = zeros(param.nIterations + 1, 1);
    refNorm = norm(u);
    for k = 0:param.nIterations
        x = U * param.coeff;
        y = pa(x, pa_coeff);
        if any(~isfinite(y)) || ~any(y)
            error('DPD:InvalidOutput', 'Unusable PA output at iteration %d.', k);
        end
        history.outputNMSEdB(k + 1) = 20 * log10(norm(y - u) / refNorm);
        if k == param.nIterations
            break  % Record the final output without an extra update.
        end

        Y = basis_function(param, y);
        postinverse = LSE(Y, x);
        param.coeff = (1 - mu) * param.coeff + mu * postinverse;
    end
    if nargout == 0
        fprintf('PA output after %d updates, complex NMSE = %.4f dB\n', ...
            param.nIterations, history.outputNMSEdB(end));
    end
end
