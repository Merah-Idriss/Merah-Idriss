function r = decode(y,p)
%DECODE Match, decimate, estimate a flat channel, slice and count errors.
%   Output columns are the lab pilot ratio and the least-squares estimate.
    r.samples = radio.convolution_RX(y(:),p.g,p.sps,numel(p.symbols));
    if p.nPilots
        a = p.symbols(1:p.nPilots);
        z = r.samples(1:p.nPilots);
        r.h = [mean(z./a), a\z];
    else
        r.h = 1;
    end
    if any(~isfinite(r.h) | abs(r.h) <= eps)
        error('radio:NoGain','Cannot invert a zero or invalid gain.');
    end
    r.payload = r.samples(p.nPilots+1:end);
    r.equalized = r.payload ./ r.h;
    q = radio.symbol_estimation_QAM(r.equalized,p.b);
    r.bits = radio.demapping_QAM(q,p.b);
    r.ber = mean(r.bits ~= p.bits,1);
end
