function [u, pa_coeff, param, fs, f0] = dpd_case(preset)
%DPD_CASE Reproduce the settings in the MATLAB script or presentation.
%   Both cases use the 30 ms record and PA coefficients from main.m.
    switch lower(preset)
        case 'script'
            fs = 200e3;
            f0 = 10e3;
            param = p(7, 3, 200, 0.99);
        case 'slides'
            fs = 500e3;
            f0 = 15e3;
            param = p(7, 3, 20, 0.99);
        otherwise
            error('DPD:Preset', 'Choose ''script'' or ''slides''.');
    end
    pa_coeff = [3+2i; 0; 5+1i; 0; 2+1i; 0; 3+1i];
    t = (0:round(0.03 * fs)-1).' / fs;
    u = exp(1i * 2 * pi * f0 * t);
end
