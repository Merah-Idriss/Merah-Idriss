function lsp = large_scale(cfg, rx)
%LARGE_SCALE Correlated UMi parameters at the receiver locations.
%   Rows follow SF, K, log10(DS), log10(ASD), log10(ASA), log10(ZSD),
%   log10(ZSA). The report's Table 3.1 fixes the signs and pair ordering.
    corr = [ 1    .5  -.4  -.5  -.4   0    0
             .5   1   -.7  -.2  -.3   0    0
            -.4  -.7   1    .5   .8   0    .2
            -.5  -.2   .5   1    .4   .5   .3
            -.4  -.3   .8   .4   1    0    .1
             0    0    0    .5   0    1    0
             0    0    .2   .3   .1   0    1];
    g = log10(1 + cfg.carrierHz / 1e9);
    delta = rx - cfg.txM;
    distanceKm = hypot(delta(1,:), delta(2,:)) / 1000;
    mu = repmat([0; 9; -7.14-.24*g; 1.21-.05*g; 1.73-.08*g; 0; .73-.1*g], ...
                1, size(rx, 2));
    mu(6,:) = max(-.21, .75 - 14.8*distanceKm + .01*abs(delta(3,:)));
    sigma = [4; 5; .38; .41; .28+.014*g; .34; .34-.04*g];
    z = sc.field(rx(1:2,:), cfg.correlationM, cfg.sinusoids);
    p = mu + sigma .* (chol(corr, 'lower') * z);
    lsp.shadowDb = p(1,:);
    lsp.kLinear = 10.^(p(2,:)/10);
    lsp.delayS = 10.^p(3,:);
    lsp.spreadRad = (pi/180)*10.^p(4:7,:);
end
