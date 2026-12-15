function A = steering_UPA_batch(Mx,My,theta,phi,d_over_lambda)
% Unit-norm calibration steering vectors, one column per direction.
kx = cos(phi(:).').*cos(theta(:).');
ky = cos(phi(:).').*sin(theta(:).');
ax = exp(1i*2*pi*d_over_lambda*((0:Mx-1).'*kx))/sqrt(Mx);
ay = exp(1i*2*pi*d_over_lambda*((0:My-1).'*ky))/sqrt(My);
A = reshape(reshape(ax,[Mx,1,numel(kx)]).*reshape(ay,[1,My,numel(ky)]), ...
    Mx*My,numel(kx));
end
