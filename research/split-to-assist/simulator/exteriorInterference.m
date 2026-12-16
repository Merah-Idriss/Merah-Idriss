function [I,info] = exteriorInterference(net,ue,p)
%EXTERIORINTERFERENCE Supplied appendix's scalar-UE exterior BS bound.
% I_BS=lambda_BS*rhoMax*Pmax*E[chi]*c_H*Upsilon*J_n(d), c_W=1.
% d=L/2-||y||_inf is horizontal boundary distance in the ORIGINAL inner square.
% For unnormalized array responses E||htilde||^2=M_BS, hence c_H=M_BS.
% The product uses the activity/LSF factorization assumed in the appendix.
if ~isempty(p.out.customFcn)
    I=p.out.customFcn(net,ue,p); I=I(:);
    assert(numel(I)==ue.n && all(isfinite(I)&I>=0),'Invalid custom exterior powers.');
    info=struct('method','custom','BS',[],'AP',[]); return
end
c=channelParameters(p,'BS');
nu=c.nu;
gain=10^(c.refLossDB/10);
meanShadow=exp(0.5*(log(10)*c.sigmaSF/10)^2);
if isfield(c,'pathGainFcn') && ~isempty(c.pathGainFcn) && ...
        ~strcmp(p.out.method,'finite_ring')
    error('BSAP:ExteriorLaw',...
        'Custom BS path law requires out.method=finite_ring or an out.customFcn.');
end
if isempty(p.out.channelPowerBound)
    cH=max(net.txM(net.isBS));
else
    cH=p.out.channelPowerBound;
end
validateattributes(cH,{'numeric'},{'scalar','finite','nonnegative'});
required=max(net.txM(net.isBS));
assert(cH>=required,'c_H must bound the actual unnormalized BS channel power M_BS.');
cW=1; % One receive antenna, unit scalar combiner; no layer index.
Gamma=p.out.rhoMax*p.out.powerMaxW*meanShadow*cH*cW;
scale=p.lambda_BS*Gamma*gain;
delta=p.L/2-max(abs(ue.xy),[],2);
assert(all(delta>=-1e-9*p.L),'Exterior bound expects UE points inside the inner square.');
delta=max(delta,0);
J=[];
switch p.out.method
    case 'closed_form_bound'
        % EXACT supplied J_n for beta(r)=Upsilon*min(1,r^(-n)).
        % Applying this horizontal envelope also bounds the 3D power law:
        % sqrt(r^2+height^2)>=r and the bounded gain is nonincreasing.
        J=zeros(ue.n,1);
        near=delta<1;
        J(near)=pi*(1-delta(near).^2)+2*pi/(nu-2);
        J(~near)=2*pi/(nu-2)*delta(~near).^(2-nu);
        Ibs=scale*J;
    case 'icc_boundary'
        % Existing FP boundary approximation, with corrected E[chi] and
        % explicit exterior load/power. Its old M^(-1/(nu-1)) factor is NOT
        % carried over to the unnormalized 2027 channel convention.
        dx=max(p.L/2-abs(ue.xy(:,1)),1);
        dy=max(p.L/2-abs(ue.xy(:,2)),1);
        C=sqrt(pi)/(nu-2)*gamma((nu-1)/2)/gamma(nu/2);
        Ibs=scale*C*(dx.^(2-nu)+dy.^(2-nu));
    case 'disk_bound'
        h=abs(p.h_BS-p.h_UT);
        % beta=Upsilon*min(1,(u^2+h^2)^(-nu/2)); exact radial integral.
        a=sqrt(max(0,1-h^2));
        split=max(delta,a);
        J=pi*max(a^2-delta.^2,0)+...
            2*pi/(nu-2)*(split.^2+h^2).^(1-nu/2);
        Ibs=scale*J;
    case 'finite_ring'
        % ICC paper Campbell integral on padded square minus inner square.
        step=p.out.quadratureSpacing;
        n=ceil(p.GuardFactor*p.L/step);
        step=p.GuardFactor*p.L/n;
        v=(-p.GuardFactor*p.L/2+step/2):step:(p.GuardFactor*p.L/2);
        [x,y]=meshgrid(v,v); xy=[x(:) y(:)];
        xy=xy(any(abs(xy)>p.L/2,2),:);
        Ibs=zeros(ue.n,1);
        for b=1:256:size(xy,1)
            z=xy(b:min(b+255,end),:);
            d2=(ue.xy(:,1)-z(:,1)').^2+(ue.xy(:,2)-z(:,2)').^2+...
                (p.h_BS-p.h_UT)^2;
            horizontal=sqrt(max(0,d2-(p.h_BS-p.h_UT)^2));
            beta=bsapPathGain(sqrt(d2),horizontal,p,'BS');
            Ibs=Ibs+sum(beta,2)*step^2;
        end
        Ibs=(scale/gain)*Ibs;
    otherwise
        error('BSAP:Exterior','Unknown exterior method %s.',p.out.method);
end
Iap=p.out.apFraction*Ibs;
I=Ibs+Iap;
info=struct('method',p.out.method,'BS',Ibs,'AP',Iap,...
    'boundaryDistance',delta,'Jn',J,'channelPowerBound',cH,...
    'combinerPowerBound',cW,'meanShadowGain',meanShadow,'GammaOut',Gamma,...
    'bsPathlossExponent',nu,'bsReferenceGain',gain);
end
