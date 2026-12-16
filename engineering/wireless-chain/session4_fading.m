function r = session4_fading(kDb,n)
%SESSION4_FADING Compare unit-mean-power envelopes with and without LOS.
    if nargin < 1, kDb = -3; end
    if nargin < 2, n = 100000; end
    r.kLinear = 10^(kDb/10);
    r.rayleigh = radio.generate_channel(n,'Rayleigh',0);
    r.rician = radio.generate_channel(n,'Rice',r.kLinear);
    r.power = [mean(abs(r.rayleigh).^2), mean(abs(r.rician).^2)];
    r.losPower = abs(mean(r.rician))^2;
end
