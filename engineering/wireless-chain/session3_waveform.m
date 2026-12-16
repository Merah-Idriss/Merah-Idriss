function r = session3_waveform(snrDb)
%SESSION3_WAVEFORM Follow 16-QAM through the two filters and sample clock.
    if nargin < 1, snrDb = 16; end
    p = radio.frame(0);
    rx = radio.awgn(p.tx,p,snrDb);
    r = radio.decode(rx,p);
    r.tx = p.tx;
    r.sampleRateHz = p.sps*p.symbolRateHz;
    r.symbols = p.symbols;
    r.filtered = conv(rx,conj(flipud(p.g)));
    r.indices = numel(p.g) + (0:numel(p.symbols)-1)*p.sps;
    r.evm = norm(r.samples-p.symbols)/norm(p.symbols);
end
