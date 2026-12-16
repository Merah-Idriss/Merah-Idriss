function out = track(cfg, rx, lsp, rays, frequencyHz)
%TRACK Propagate fixed scatterers. Sum all rays before the next snapshot.
%   Carrier phase already includes motion, so a separate Doppler multiplier
%   would count the terminal displacement twice.
    speedOfLight = 3e8;
    waveNumber = 2*pi / cfg.wavelengthM;
    a = cfg.rollRad;
    rotation = diag([-1 -1 1]) * [1 0 0; 0 cos(a) -sin(a); 0 sin(a) cos(a)];
    tx = sc.array_positions(cfg.txShape, cfg.wavelengthM);
    panel = rotation * sc.array_positions(cfg.rxShape, cfg.wavelengthM);
    nRx = size(panel, 2);
    nTx = size(tx, 2);
    nFrames = size(rx, 2);
    nPaths = numel(rays.share) + 1;
    nTones = numel(frequencyHz);
    out.H = complex(zeros(nRx, nTx, nTones, nFrames));
    out.delayS = zeros(nPaths, nFrames);
    out.power = zeros(nPaths, nFrames);
    out.lossDb = sc.path_loss(vecnorm(rx - cfg.txM), cfg.carrierHz) + lsp.shadowDb;
    for t = 1:nFrames
        direct = rx(:,t) - cfg.txM;
        distance = norm(direct);
        last = rays.lastM - rx(:,t);
        lastM = vecnorm(last);
        if any(lastM < eps)
            error('sc:Geometry', 'Receiver coincides with a scattering point.');
        end
        departure = [direct/distance, rays.departure];
        arrival = [-direct/distance, last ./ lastM];
        pathM = [distance, rays.fixedM + lastM];
        k = lsp.kLinear(t);
        power = [k, rays.share] / (1 + k);
        out.delayS(:,t) = pathM.' / speedOfLight;
        out.power(:,t) = power.';
        element = sc.element_response(departure, arrival, cfg, rays, rotation);
        phase = [0, rays.phaseRad] - waveNumber*pathM;
        gain = sqrt(power) .* element .* exp(1i*phase) * 10^(-out.lossDb(t)/20);

        % Plane waves at each array, frequency-selective delay per ray.
        ar = exp(1i*waveNumber * (panel.'*arrival));
        at = exp(1i*waveNumber * (tx.'*departure));
        steering = reshape(reshape(ar, nRx, 1, []) .* reshape(at, 1, nTx, []), nRx*nTx, nPaths);
        response = exp(-2i*pi * out.delayS(:,t) * frequencyHz);
        out.H(:,:,:,t) = reshape((steering .* gain)*response, nRx, nTx, nTones);
    end
    out.rmsDelayS = sc.spread(out.delayS, out.power);
end
