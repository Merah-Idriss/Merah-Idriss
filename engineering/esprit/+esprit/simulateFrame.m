function [X, trace] = simulateFrame(model, snrDb)
%SIMULATEFRAME Generate independent QAM waveforms and receive one array frame.
%   X = esprit.simulateFrame(model, snrDb) returns numSensors-by-numSymbols
%   matched-filter snapshots. Use +Inf for a noiseless frame. The optional
%   second output exposes intermediate arrays for inspection.
%   The caller controls the random stream, so successive calls draw new data.

    if ~isnumeric(snrDb) || ~isscalar(snrDb) || ~isreal(snrDb) || ...
            isnan(snrDb) || snrDb == -Inf
        error('esprit:Snr', 'Use a real SNR in dB or +Inf for a noiseless frame.');
    end
    cfg = model.cfg;
    bitCount = cfg.numSymbols * cfg.bitsPerSymbol;

    % In the lab helpers each column holds one independent source frame.
    bits = randi([0, 1], bitCount, model.numSources);
    symbols = esprit.chain.mapping_QAM(bits, cfg.bitsPerSymbol);
    tx = esprit.chain.convolution_TX(symbols, model.pulse, cfg.sps);

    % Use complex envelopes. A common carrier and its conjugate cancel
    % exactly in this narrowband channel. Each sensor gets one row.
    [clean, A] = propagation(tx.', cfg.anglesDeg, cfg.numSensors, cfg.spacingLambda);

    % Preserve the measured, per-sensor power convention of Generation.m.
    % The mean includes both RRC tails. Noise is added before matched filtering.
    sensorPower = mean(abs(clean).^2, 2);
    noiseVariance = cfg.sps * sensorPower / 10^(snrDb/10);
    if isinf(snrDb)
        received = clean;
    else
        z = randn(size(clean)) + 1i * randn(size(clean));
        received = clean + sqrt(noiseVariance/2) .* z;
    end

    % Valid convolution removes both filter delays. Do not trim X a second time.
    samples = esprit.chain.convolution_RX(received.', model.pulse, ...
                                           cfg.sps, cfg.numSymbols);
    X = samples.';

    if nargout > 1
        trace.bits = bits.';
        trace.symbols = symbols.';
        trace.transmitted = tx.';
        trace.steering = A;
        trace.noiseless = clean;
        trace.received = received;
        trace.noiseVariance = noiseVariance;
    end
end
