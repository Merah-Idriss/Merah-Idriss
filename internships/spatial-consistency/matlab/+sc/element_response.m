function gain = element_response(departure, arrival, cfg, rays, rotation)
%ELEMENT_RESPONSE Project polarised fields into the rolled receiver frame.
%   Direction columns point outwards from each antenna. The receive panel
%   faces -x, the transmit panel +x. Patterns return field amplitudes.
    local = rotation.' * arrival;
    [rxGain, localVertical] = pattern(local);
    [txGain, ~] = pattern(departure);
    [~, vertical, horizontal] = pattern(arrival);
    rotatedVertical = rotation * localVertical;
    cosNu = sum(rotatedVertical .* vertical, 1);
    sinNu = sum(rotatedVertical .* horizontal, 1);
    v = cosNu*cos(cfg.slantRad) + sinNu*sin(cfg.slantRad);
    % The facing receive panel reverses the horizontal slant convention.
    h = sinNu*cos(cfg.slantRad) - cosNu*sin(cfg.slantRad);
    gain = rxGain .* txGain .* (v .* rays.fieldV + h .* rays.fieldH);
end

function [gain, vertical, horizontal] = pattern(direction)
    az = atan2(direction(2,:), direction(1,:));
    el = atan2(direction(3,:), hypot(direction(1,:), direction(2,:)));
    attenuation = min(30, 12*(az.^2 + el.^2)/(65*pi/180)^2);
    gain = 10.^((8 - attenuation)/20);
    vertical = [-sin(el).*cos(az); -sin(el).*sin(az); cos(el)];
    horizontal = [-sin(az); cos(az); zeros(size(az))];
end
