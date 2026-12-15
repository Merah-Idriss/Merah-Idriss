function metrics = nmse(data, options)
%NMSE Error powers in dB for in-phase, quadrature, magnitude and complex data.
%   data.Meas is the reference and data.Est is the signal under test.
%   Normalize 'on' (default) matches RMS levels using a positive gain.
%   Normalize 'off' preserves gain and phase errors at the amplifier output.
%   This self-contained implementation uses only vector norms.
    if nargin < 2
        options.Normalize = 'on';
    end
    ref = data.Meas(:);
    est = data.Est(:);
    if isempty(ref) || numel(ref) ~= numel(est) || ~any(ref) || ...
            any(~isfinite(ref)) || any(~isfinite(est))
        error('DPD:MetricInput', ...
            'Expected finite vectors of equal length and a nonzero reference.');
    end
    if strcmpi(options.Normalize, 'on')
        if ~any(est)
            error('DPD:ZeroEstimate', 'A zero estimate cannot be normalized.');
        end
        est = est * (norm(ref) / norm(est));
    elseif ~strcmpi(options.Normalize, 'off')
        error('DPD:Normalization', 'Set Normalize to ''on'' or ''off''.');
    end
    metrics.I   = error_dB(real(ref), real(est));
    metrics.Q   = error_dB(imag(ref), imag(est));
    metrics.Mag = error_dB(abs(ref), abs(est));
    metrics.Z   = error_dB(ref, est);
end

function value = error_dB(ref, est)
    if ~any(ref)
        value = NaN;  % No reference energy in this component.
    else
        value = 20 * log10(norm(est - ref) / norm(ref));
    end
end
