function rays = rays(cfg, cluster)
%RAYS Expand each diffuse cluster into twenty polarised propagation paths.
%   A ray has a departure and an arrival direction. Two fixed interaction
%   points allow both angles and the initial path length to hold together.
    offsets = [.0447 .1413 .2492 .3715 .5129 .6797 .8844 1.1481 1.5195 2.1551];
    offsets = reshape([offsets; -offsets], [], 1);
    count = numel(offsets);
    n = cfg.clusterCount;
    r = cfg.rxM - cfg.txM;
    az = atan2(r(2), r(1));
    el = atan2(r(3), hypot(r(1), r(2)));
    angles = repelem(cluster.offsetRad + [az az+pi el -el], count, 1);
    intraRad = (pi/180)*[5 11 3 7];
    for c = 1:n
        idx = (c-1)*count + (1:count);
        for col = 1:4
            angles(idx,col) = angles(idx,col) + intraRad(col)*offsets(randperm(count));
        end
    end
    departure = directions(angles(:,1), angles(:,3));
    arrival = directions(angles(:,2), angles(:,4));
    lengthM = norm(r) + 3e8*repelem(cluster.delayS.', count);
    % Solve 2*s + |r + s*(arrival-departure)| = length for the end legs.
    lo = zeros(size(lengthM));
    hi = lengthM/2;
    for iteration = 1:48
        s = (lo + hi)/2;
        short = 2*s + vecnorm(r + (arrival-departure).*s) < lengthM;
        lo(short) = s(short);
        hi(~short) = s(~short);
    end
    rays.lastM = cfg.rxM + arrival.*s;
    rays.firstM = cfg.txM + departure.*s;
    rays.fixedM = s + vecnorm(rays.lastM - rays.firstM);
    rays.departure = departure;
    rays.share = repelem(cluster.share.'/count, count);
    rays.cluster = repelem(1:n, count);
    rays.phaseRad = 2*pi*rand(1, n*count);

    % Cluster and ray terms share a spatial correlation distance.
    scale = mean(cfg.correlationM);
    z = sc.field(cfg.rxM(1:2), repmat(scale, 1, n*(2+count)), cfg.sinusoids).';
    meanXprDb = 9 + 3*z(1:n);
    circular = atan(10.^(-(meanXprDb + 3*z(n+1:2*n))/20));
    xprDb = repelem(meanXprDb, count) + 3*z(2*n+1:end);
    gamma = atan(10.^(-xprDb/20));
    kappa = repelem(circular, count);
    slant = cfg.slantRad;
    % First column is the deterministic LOS polarisation response.
    rays.fieldV = [cos(slant), cos(slant)*cos(gamma).*exp(1i*kappa) + ...
                              sin(slant)*sin(gamma).*exp(-1i*kappa)];
    rays.fieldH = [-sin(slant), (cos(slant)*sin(gamma) - ...
                                 sin(slant)*cos(gamma)).*exp(1i*kappa)];
end

function unit = directions(azimuth, elevation)
    unit = [cos(elevation).*cos(azimuth), cos(elevation).*sin(azimuth), ...
            sin(elevation)].';
end
