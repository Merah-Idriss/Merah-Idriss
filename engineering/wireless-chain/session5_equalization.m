function r = session5_equalization(snrDb,nFrames,kDb)
%SESSION5_EQUALIZATION Compare pilot-ratio averaging with least squares.
%   Independent Rice coefficient per frame. Use kDb = -Inf for Rayleigh.
    if nargin < 1, snrDb = 20; end
    if nargin < 2, nFrames = 100; end
    if nargin < 3, kDb = 6; end
    r.channel = radio.generate_channel(nFrames,'Rice',10^(kDb/10)).';
    r.estimate = zeros(nFrames,2);
    r.ber = zeros(nFrames,2);
    for f = 1:nFrames
        p = radio.frame(10);
        rx = radio.awgn(r.channel(f)*p.tx,p,snrDb);
        d = radio.decode(rx,p);
        r.estimate(f,:) = d.h;
        r.ber(f,:) = d.ber;
    end
    r.meanBer = mean(r.ber,1);
    r.mse = mean(abs(r.estimate-r.channel).^2,1);
    r.lastFrame = d;
end
