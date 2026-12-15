function x = wrap_to_pi_local(x)
%WRAP_TO_PI_LOCAL Wrap angles in radians without a Mapping Toolbox dependency.

x = mod(x + pi, 2*pi) - pi;

end
