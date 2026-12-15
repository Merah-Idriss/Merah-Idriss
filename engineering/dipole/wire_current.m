function out = wire_current(n,order)
% WIRE_CURRENT Segment integration of the thin-wire kernel.
% The feed is at z=0. Express all lengths in wavelengths (lambda=1).
if nargin<1, n=25; end
if nargin<2, order=100; end
assert(isscalar(n) && n>=3 && mod(n,2)==1 && order==floor(order) && order>=2);
lengthWire = .47;
radius = .005;
k = 2*pi;
d = lengthWire/(n+1);
z = ((1:n)'-(n+1)/2)*d;
% Translation invariance gives a symmetric complex Toeplitz matrix.
offset = (0:n-1)'*d;
u = offset + d*(((1:order)-.5)/order-.5);
r = @(v) sqrt(v.^2+radius^2);
G = @(v) exp(-1i*k*r(v))./r(v);
kernel = (G(u+d)+G(u-d)-2*cos(k*d)*G(u))/(4*pi);
column = d*mean(kernel,2);
Z = toeplitz(column,column.');
feed = zeros(n,1);
feed((n+1)/2) = 1;
current = Z\feed;
out.residual = norm(Z*current-feed);
out.position = [-lengthWire/2;z;lengthWire/2];
out.current = [0;current/current((n+1)/2);0];
if nargout==0
    plot(out.position,abs(out.current),'o-'); grid on;
    xlabel('Position (wavelengths)'); ylabel('Current magnitude / feed magnitude');
end
end
