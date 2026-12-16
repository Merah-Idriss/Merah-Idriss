function g = raised_cosine(rolloff,span,sps,shape)
%RAISED_COSINE Unit-energy RC or root RC from Session 2. Time units are T.
    validateattributes(rolloff,{'numeric'},{'real','scalar','>=',0,'<=',1});
    validateattributes(span,{'numeric'},{'real','scalar','integer','positive'});
    validateattributes(sps,{'numeric'},{'real','scalar','integer','positive'});
    if mod(span*sps,2) ~= 0
        error('chain:Pulse','span*sps must be even.');
    end
    t = (-span*sps/2:span*sps/2)/sps;
    a = rolloff;
    if ~any(strcmpi(shape,{'normal','sqrt'}))
        error('chain:Shape','Choose normal (RC) or sqrt (RRC).');
    end
    if a == 0
        g = sinc_pi(t);
    elseif strcmpi(shape,'normal')
        singular = abs(abs(2*a*t)-1) < 1e-12;
        d = 1-(2*a*t).^2;
        d(singular) = 1;
        g = sinc_pi(t).*cos(pi*a*t)./d;
        g(singular) = (pi/4)*sinc_pi(1/(2*a));
    else
        % Evaluate removable singularities analytically, including t=0.
        singular = abs(abs(4*a*t)-1) < 1e-12;
        d = 1-(4*a*t).^2;
        d(singular) = 1;
        g = ((1-a)*sinc_pi((1-a)*t) + (4*a/pi)*cos(pi*(1+a)*t))./d;
        g(singular) = (a/sqrt(2))*((1+2/pi)*sin(pi/(4*a)) + ...
                                      (1-2/pi)*cos(pi/(4*a)));
    end
    g = g / norm(g);
end

function y = sinc_pi(x)
    y = ones(size(x));
    nz = (x ~= 0);
    y(nz) = sin(pi*x(nz))./(pi*x(nz));
end
