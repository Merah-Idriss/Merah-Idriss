function observation = observe(clean, snrDb, repetitions)
%OBSERVE Add circular complex Gaussian noise with a per-tone SNR.
%   Average signal power across pilot symbols at each frequency. A single
%   column may be repeated for independent Monte Carlo experiments.
    if nargin < 3
        repetitions = 1;
    end
    validateattributes(repetitions, {'double'}, {'integer','positive','finite','scalar'});
    validateattributes(snrDb, {'double'}, {'scalar','real','nonnan'});
    if snrDb == -Inf
        error('doa:Snr', 'For a noise-free experiment use positive infinity.');
    end
    if repetitions > 1 && size(clean,2) ~= 1
        error('doa:Trials', 'Repeated trials require one clean frequency signature.');
    end
    observation = repmat(clean, 1, repetitions);
    if snrDb == Inf
        return
    end
    scale = sqrt(mean(abs(clean).^2, 2)/2) * 10^(-snrDb/20);
    z = randn(size(observation)) + 1i*randn(size(observation));
    observation = observation + scale.*z;
end
