function r = session2_pulses(beta,sps,span)
%SESSION2_PULSES Sample the RC pulse and a finite matched RRC pair.
    if nargin < 1, beta = 0.5; end
    if nargin < 2, sps = 4; end
    if nargin < 3, span = 16; end
    g = radio.raised_cosine(beta,span,sps,'sqrt');
    r.rc = radio.raised_cosine(beta,span,sps,'normal');
    r.rrc = g;
    r.t = (-span*sps/2:span*sps/2)/sps;
    r.cascade = conv(g,conj(flipud(g)));
    centre = numel(g);
    taps = r.cascade(centre+(-span:span)*sps);
    r.mainTap = taps(span+1);
    taps(span+1) = 0;
    r.isiEnergy = sum(abs(taps).^2);
    r.frequency = (-2048:2047)*sps/4096;
    r.spectrum = abs(fftshift(fft(g,4096))).^2;
end
