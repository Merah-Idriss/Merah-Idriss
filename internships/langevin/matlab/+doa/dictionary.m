function dict = dictionary(cfg, rangeM)
%DICTIONARY Project the two spherical components and normalise each angle.
%   Signatures are frequencies by polar angles. Phi is known and fixed.
    validateattributes(rangeM, {'double'}, {'real','finite','scalar','positive'});
    validateattributes(cfg.waveSpeedMps, {'double'}, {'real','finite','scalar','positive'});
    validateattributes(cfg.azimuthDeg, {'double'}, {'real','finite','scalar'});
    data = load(cfg.file, 'frequencyHz', 'thetaDeg', 'phiDeg', 'E_theta', 'E_phi');
    f = data.frequencyHz(:);
    theta = data.thetaDeg(:).';
    phi = cfg.azimuthDeg;
    idx = find(abs(data.phiDeg-phi) < 1e-8);
    if numel(idx) ~= 1
        error('doa:Azimuth', 'Choose an azimuth present in the field file.');
    end
    shape = [numel(f), numel(data.phiDeg), numel(theta)];
    if ~isequal(size(data.E_theta), shape) || ~isequal(size(data.E_phi), shape) ...
            || any(diff(f)<=0) || any(f<=0) || any(diff(theta)<=0) ...
            || any(~isfinite([f; theta(:)]))
        error('doa:Axes', 'Check the field dimensions and coordinate axes.');
    end
    et = reshape(data.E_theta(:,idx,:), numel(f), []);
    ep = reshape(data.E_phi(:,idx,:), numel(f), []);
    switch validatestring(cfg.component, {'x','y'})
        case 'x'
            projected = cosd(phi) * (et .* cosd(theta)) - sind(phi)*ep;
        case 'y'
            projected = sind(phi) * (et .* cosd(theta)) + cosd(phi)*ep;
    end
    dict.thetaDeg = theta;
    dict.frequencyHz = f;
    dict.rangeM = rangeM;
    dict.waveNumber = 2*pi*f/cfg.waveSpeedMps;
    % The range-dependent amplitude cancels under column normalisation.
    field = projected .* exp(-1i*dict.waveNumber*rangeM);
    dict.signatures = doa.normalise(field);
end
