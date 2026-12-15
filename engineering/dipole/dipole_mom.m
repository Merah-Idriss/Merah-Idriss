function out = dipole_mom(n, showPlot)
%DIPOLE_MOM Thin straight wire with a central delta-gap excitation.
%   Discretize the reduced-kernel Pocklington equation using piecewise
%   sinusoidal currents. Distances are in metres. Only the shape is plotted.
    if nargin<1, n=25; end
    if nargin<2, showPlot=true; end
    validateattributes(n,{'numeric'},{'scalar','integer','>=',3,'odd'});
    f=300e6; c=299792458; lambda=c/f; k=2*pi/lambda;
    len=.47*lambda; radius=.005*lambda; dz=len/(n+1);
    z=linspace(-len/2,len/2,n+2);
    % Interior nodes are unknown. Both endpoints carry zero current.
    impedance=zeros(n);
    for row=1:n
        kernel=@(u) green(u,z(row),radius,k)+green(u,z(row+2),radius,k) ...
            -2*cos(k*dz)*green(u,z(row+1),radius,k);
        for col=1:n
            centre=z(col+1);
            impedance(row,col)=integral(kernel,centre-dz/2,centre+dz/2);
        end
    end
    rhs=zeros(n,1);
    rhs((n+1)/2)=-1i*2*pi*f*8.8541878128e-12*sin(k*dz)/k;
    coeff=[0;impedance\rhs;0];
    % Use both neighbouring coefficients on each segment.
    grid=linspace(-len/2,len/2,100*(n+1)+1)';
    j=min(n+1,max(1,1+floor((grid+len/2)/dz)));
    u=grid-reshape(z(j),[],1);
    current=(coeff(j).*sin(k*(dz-u))+coeff(j+1).*sin(k*u))/sin(k*dz);
    magnitude=abs(current)/max(abs(current));
    assert(max(abs(magnitude-flipud(magnitude)))<1e-6,'Symmetry check failed.');
    out=struct('z',grid,'current',current,'normalized',magnitude,'rcond',rcond(impedance));
    if showPlot
        figure('Color','w'); plot(grid/len,magnitude,'LineWidth',2);
        xlabel('Position / wire length'); ylabel('Normalized current magnitude'); grid on;
    end
end

function v=green(u,centre,a,k)
    r=hypot(a,u-centre);
    v=exp(-1i*k*r)./(4*pi*r);
end
