function out = mobile_channel(showPlot)
%MOBILE_CHANNEL Follow the same plane waves as a mobile moves in a straight line.
%   Reusing angles and initial phases across the route makes neighbouring
%   channel samples correlated. Independent redraws form a control.
    if nargin<1, showPlot=true; end
    old = rng; restore = onCleanup(@() rng(old)); %#ok<NASGU>
    rng(6,'twister');
    c = 299792458;
    wavelength = c/3.5e9;
    speed = 3;                  % m/s
    distance = (0:1/40:25)'*wavelength;
    t = distance/speed;
    rays = 128;
    bearing = 2*pi*rand(1,rays);
    fd = speed*cos(bearing)/wavelength;
    phase = 2*pi*rand(1,rays);
    % Each phasor has power 1/rays. The sum has unit power in expectation.
    h = sum(exp(1i*(2*pi*t*fd+phase)),2)/sqrt(rays);
    redraw = sum(exp(2i*pi*rand(numel(t),rays)),2)/sqrt(rays);
    lag = (0:80)';
    out = struct('position',distance,'response',h,'lag',distance(lag+1), ...
        'continuous',acf(h,lag),'independent',acf(redraw,lag), ...
        'reference',besselj(0,2*pi*distance(lag+1)/wavelength));
    assert(abs(out.continuous(1)-1)<1e-10 && max(abs(fd))<=speed/wavelength);
    if showPlot
        figure('Color','w');
        plot(out.lag/wavelength,[real(out.continuous),real(out.independent), ...
            out.reference],'LineWidth',1.5);
        legend('Fixed rays','Redrawn rays','Isotropic ensemble');
        xlabel('Separation in wavelengths'); ylabel('Real part of correlation'); grid on;
    end
end

function r = acf(z,lag)
% Normalize the lag products by the zero-lag sample power of the whole path.
    r = zeros(size(lag));
    for n=1:numel(lag)
        k=lag(n);
        r(n)=mean(conj(z(1:end-k)).*z(k+1:end))/mean(abs(z).^2);
    end
end
