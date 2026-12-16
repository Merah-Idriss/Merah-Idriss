function cluster = clusters(cfg, lsp)
%CLUSTERS Draw initial excess delays, angular offsets and diffuse powers.
%   The zeroth-delay direct component participates in spread matching.
    n = cfg.clusterCount;
    scales = cfg.correlationM([3 4 5 6 7]);
    z = sc.field(cfg.rxM(1:2), repelem(scales, n), cfg.sinusoids);
    u = 0.5 * erfc(-reshape(z, n, 5) / sqrt(2));
    delay = -log(max(realmin, min(1 - eps, u(:,1))));
    offset = pi * (u(:,2:5) - 0.5);
    attenuation = 1.2*delay + 0.56*sum(offset(:,1:2).^2, 2) ...
                  + 0.76*sum(abs(offset(:,3:4)), 2);
    diffuse = exp(-attenuation);
    cluster.share = diffuse / sum(diffuse);
    k = lsp.kLinear(1);
    power = [k; cluster.share] / (1 + k);
    cluster.delayS = delay * (lsp.delayS(1) / sc.spread([0; delay], power));
    measured = sc.spread([zeros(1,4); offset], power, true);
    scale = min([3 3 1.5 1.5], lsp.spreadRad(:,1).' ./ max(measured, eps));
    cluster.offsetRad = offset .* scale;
end
