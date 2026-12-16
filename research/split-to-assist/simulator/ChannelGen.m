function base = ChannelGen(net,ue,p)
%CHANNELGEN Reusable finite-ray channels and shadow-free channel statistics.
% Each TX is SU: H0{t} is M_t-by-U-by-N_MC.  Steering vectors have unit
% modulus entries, so trace(R0{t}(:,:,u))=M_t.  CORRELATED freezes scattering
% angles/K for a link and redraws ray gains and the random LoS phase per MC.
% UNCORRELATED means uncorrelated DIFFUSE fading; its Rician LoS is retained.
% No global RNG mutation survives this function and no nested parfor is used.

c = settings(p);
cBS = settings(p,fieldOr(p.bs,'channel',struct));
cAP = settings(p,fieldOr(p.ap,'channel',struct));
nt = size(net.txXY,1);
nu = size(ue.xy,1);
if isfield(net,'grid') && isfield(net.grid,'xy')
    gridXY = double(net.grid.xy);
else
    gridXY = zeros(0,2);
end
ng = size(gridXY,1);
netID = fieldOr(net,'id',1);
ueID = fieldOr(ue,'realization',fieldOr(ue,'seed',1));
jobSeed = bsapChannelSeed(c.seed,'channels',netID,ueID);

base = struct;
base.H0 = cell(nt,1); base.E = cell(nt,1); base.R0 = cell(nt,1);
base.gridR0 = cell(nt,1);
base.pathGain = zeros(nt,nu); base.gridPathGain = zeros(nt,ng);
base.K = zeros(nt,nu); base.gridK = zeros(nt,ng);
base.kappa = zeros(nt,1); base.modelByTX = cell(nt,1);
base.precision = c.precision; base.nMC = c.nMC;
base.model = c.model; base.seed = jobSeed;
base.modelBS = cBS.model; base.modelAP = cAP.model;
base.netID = netID; base.ueRealization = ueID;
base.normalization = 'unnormalized steering vectors: trace(R0)=M';
base.channelDescription = c.model;
if strcmp(c.model,'uncorrelated')
    base.channelDescription = 'Rician LoS plus uncorrelated diffuse fading';
end

mvec = double(net.txM(:));
bytesComplex = 16;
if strcmp(c.precision,'single'), bytesComplex = 8; end
base.estimatedBytes = bytesComplex*(2*c.nMC*nu*sum(mvec) ...
    +(nu+ng)*sum(mvec.^2));
maxGiB = nestedOr(p,'compute','maxChannelGB',4);
if base.estimatedBytes > maxGiB*1024^3
    warning('BSAP:ChannelMemory', ...
        ['Reusable channel arrays require approximately %.2f GiB before ', ...
        'shadowed copies. Reduce N_MC/grid size or select single precision.'], ...
        base.estimatedBytes/1024^3);
end

for t = 1:nt
    if net.isBS(t)
        array = p.bs; c = cBS;
    else
        array = p.ap; c = cAP;
    end
    base.kappa(t) = c.kappa;
    base.modelByTX{t} = c.model;
    mh = double(array.MH); mv = double(array.MV);
    validateattributes(mh,{'numeric'},{'scalar','integer','positive'});
    validateattributes(mv,{'numeric'},{'scalar','integer','positive'});
    m = mh*mv;
    if m ~= mvec(t)
        error('BSAP:ArraySize','net.txM(%d) differs from MH*MV.',t);
    end
    antenna = arrayPositions(mh,mv,c.wavelength,array);
    ht = double(net.txHeight(t));
    base.H0{t} = complex(zeros(m,nu,c.nMC,c.precision));
    base.E{t} = complex(zeros(m,nu,c.nMC,c.precision));
    base.R0{t} = complex(zeros(m,m,nu,c.precision));
    base.gridR0{t} = complex(zeros(m,m,ng,c.precision));
    refLoss = c.refLossDB(min(t,numel(c.refLossDB)));
    if numel(c.refLossDB) == 2
        refLoss = c.refLossDB(1+~logical(net.isBS(t)));
    end
    exponent = c.nu(min(t,numel(c.nu)));
    if numel(c.nu) == 2
        exponent = c.nu(1+~logical(net.isBS(t)));
    end
    for u = 1:nu
        xy = double(ue.xy(u,:));
        st = linkStatistics(net.txXY(t,:),ht,xy,antenna,c, ...
            bsapChannelSeed(jobSeed,'link',t,xy));
        base.pathGain(t,u) = pathGain(net.txXY(t,:),ht,xy,c,refLoss,exponent);
        base.K(t,u) = st.K;
        base.R0{t}(:,:,u) = castComplex(st.R0,c.precision);
        [ru,rn,guard] = bsapChannelRandom(bsapChannelSeed(jobSeed,'fast',t,u)); %#ok<NASGU>
        for first = 1:c.blockMC:c.nMC
            last = min(c.nMC,first+c.blockMC-1);
            n = last-first+1;
            phase = castComplex(exp(2i*pi*ru(1,n)),c.precision);
            a0 = castComplex(st.a0,c.precision);
            if strcmp(c.model,'correlated')
                gains = castComplex((rn(c.rays,n)+1i*rn(c.rays,n))/sqrt(2*c.rays),c.precision);
                diffuse = castComplex(st.rays,c.precision)*gains;
            else
                diffuse = castComplex((rn(m,n)+1i*rn(m,n))/sqrt(2),c.precision);
            end
            block = st.losAmp*(a0*phase)+st.diffuseAmp*diffuse;
            base.H0{t}(:,u,first:last) = reshape(block,m,1,n);
            noise = castComplex((rn(m,n)+1i*rn(m,n))/sqrt(2),c.precision);
            base.E{t}(:,u,first:last) = reshape(noise,m,1,n);
        end
        clear guard
    end
    for g = 1:ng
        xy = gridXY(g,:);
        % Equal UE/grid coordinates share the same frozen link statistics.
        st = linkStatistics(net.txXY(t,:),ht,xy,antenna,c, ...
            bsapChannelSeed(jobSeed,'link',t,xy));
        base.gridPathGain(t,g) = pathGain(net.txXY(t,:),ht,xy,c,refLoss,exponent);
        base.gridK(t,g) = st.K;
        base.gridR0{t}(:,:,g) = castComplex(st.R0,c.precision);
    end
end
allXY = [double(ue.xy);gridXY];
base.shadowBS = shadowGeometry(allXY,cBS,jobSeed);
if sameShadowSettings(cBS,cAP)
    base.shadowAP = base.shadowBS;
else
    base.shadowAP = shadowGeometry(allXY,cAP,jobSeed);
end
base.shadowBS.nUE = nu; base.shadowBS.nGrid = ng;
base.shadowAP.nUE = nu; base.shadowAP.nGrid = ng;
base.shadow = base.shadowBS; % Compatibility alias; each TX selects its type.
end

function c = settings(p,override)
if nargin>1 && ~isempty(override)
    if ~isstruct(override), error('BSAP:ChannelOverride','Type channel overrides must be a struct.'); end
    names=fieldnames(override);
    if ~isfield(p,'channel'), p.channel=struct; end
    for k=1:numel(names)
        if ~isempty(override.(names{k})), p.channel.(names{k})=override.(names{k}); end
    end
end
c.seed = fieldOr(p,'seed',1);
c.nMC = fieldOr(p,'N_MC',32);
c.precision = char(nestedOr(p,'compute','precision', ...
    nestedOr(p,'channel','precision','single')));
c.model = lower(char(nestedOr(p,'channel','model','correlated')));
if ~any(strcmp(c.precision,{'single','double'}))
    error('BSAP:Precision','compute.precision must be single or double.');
end
if ~any(strcmp(c.model,{'correlated','uncorrelated'}))
    error('BSAP:ChannelModel','channel.model must be correlated or uncorrelated.');
end
c.fc = fieldOr(p,'f_c',3.5e9);
c.wavelength = 299792458/c.fc;
c.hUT = fieldOr(p,'h_UT',1.5);
c.nu = double(nestedOr(p,'channel','nu',3.52));
c.refLossDB = double(nestedOr(p,'channel','refLossDB', ...
    -32.5-20*log10(c.fc/1e9)));
c.KmuDB = nestedOr(p,'channel','KmuDB',9);
c.KsigmaDB = nestedOr(p,'channel','KsigmaDB',5);
c.rays = nestedOr(p,'channel','Lrays',34);
c.azSpread = nestedOr(p,'channel','azSpreadDeg',15)*pi/180;
c.elSpread = nestedOr(p,'channel','elSpreadDeg',5)*pi/180;
c.pas = lower(char(nestedOr(p,'channel','pas','laplacian')));
c.rayWeights = lower(char(nestedOr(p,'channel','rayWeights','equal')));
c.blockMC = nestedOr(p,'compute','channelBlockMC',32);
c.sigmaSF = nestedOr(p,'channel','sigmaSF',4);
c.dCorr = nestedOr(p,'channel','dCorr',50);
c.shadowModes = nestedOr(p,'channel','nShadowModes',64);
c.shadowMethod = lower(char(nestedOr(p,'channel','shadowMethod','auto')));
c.exactShadowMaxPoints = nestedOr(p,'channel','exactShadowMaxPoints',900);
c.useLOSProbability = nestedOr(p,'channel','useLOSProbability',false);
c.losProbability = nestedOr(p,'channel','losProbability',[]);
c.pathGainFcn = nestedOr(p,'channel','pathGainFcn',[]);
c.kappa = nestedOr(p,'channel','kappa',0);
validateattributes(c.nMC,{'numeric'},{'scalar','integer','positive'});
validateattributes(c.rays,{'numeric'},{'scalar','integer','positive'});
validateattributes(c.blockMC,{'numeric'},{'scalar','integer','positive'});
validateattributes(c.shadowModes,{'numeric'},{'scalar','integer','positive'});
validateattributes(c.sigmaSF,{'numeric'},{'scalar','nonnegative','finite'});
validateattributes(c.KsigmaDB,{'numeric'},{'scalar','nonnegative','finite'});
validateattributes(c.kappa,{'numeric'},{'scalar','>=',0,'<=',1,'finite'});
if ~isempty(c.pathGainFcn) && ~isa(c.pathGainFcn,'function_handle')
    error('BSAP:PathGainFunction','channel.pathGainFcn must be empty or a function handle.');
end
if any(c.nu <= 2), error('BSAP:PathExponent','Path exponents must exceed two.'); end
if ~strcmp(c.rayWeights,'equal')
    error('BSAP:RayWeights','Only normalized equal-power scattering rays are implemented.');
end
if ~any(strcmp(c.pas,{'laplacian','gaussian'}))
    error('BSAP:PAS','channel.pas must be laplacian or gaussian.');
end
end

function ant = arrayPositions(mh,mv,wavelength,array)
[ih,iv] = ndgrid(0:mh-1,0:mv-1);
spacing = fieldOr(array,'spacingLambda',0.5);
if isscalar(spacing), spacing = [spacing spacing]; end
if numel(spacing) ~= 2
    error('BSAP:ArraySpacing','spacingLambda must have one or two elements.');
end
dh = fieldOr(array,'dH',wavelength*spacing(1));
dv = fieldOr(array,'dV',wavelength*spacing(2));
ant = [zeros(numel(ih),1),ih(:)*dh,iv(:)*dv];
orientation = fieldOr(array,'orientationDeg',[0 0 0]);
if numel(orientation) ~= 3
    error('BSAP:ArrayOrientation','orientationDeg is [yaw pitch roll] in degrees.');
end
a = double(orientation(:))*pi/180;
rz = [cos(a(1)) -sin(a(1)) 0;sin(a(1)) cos(a(1)) 0;0 0 1];
ry = [cos(a(2)) 0 sin(a(2));0 1 0;-sin(a(2)) 0 cos(a(2))];
rx = [1 0 0;0 cos(a(3)) -sin(a(3));0 sin(a(3)) cos(a(3))];
ant = ant*(rz*ry*rx).';
end

function s = linkStatistics(tx,ht,xy,ant,c,seed)
[ru,rn,guard] = bsapChannelRandom(seed); %#ok<NASGU>
% Same relative-vector convention as the manuscript: s_3D - y_3D.
delta = [double(tx)-xy,ht-c.hUT];
az = atan2(delta(2),delta(1));
el = atan2(delta(3),hypot(delta(1),delta(2)));
s.a0 = steering(az,el,ant,c.wavelength);
kdB = c.KmuDB+c.KsigmaDB*rn(1,1);
s.K = 10^(kdB/10);
if c.useLOSProbability
    if isempty(c.losProbability)
        error('BSAP:LOSProbability', ...
            'An explicit channel.losProbability is required when LOS gating is enabled.');
    end
    if isa(c.losProbability,'function_handle')
        prob = c.losProbability(hypot(delta(1),delta(2)));
    else
        prob = c.losProbability;
    end
    validateattributes(prob,{'numeric'},{'scalar','>=',0,'<=',1});
    if ru(1,1)>prob, s.K = 0; end
end
s.diffuseAmp = sqrt(1/(1+s.K));
s.losAmp = sqrt(1-1/(1+s.K));
m = size(ant,1);
if strcmp(c.model,'correlated')
    if strcmp(c.pas,'laplacian')
        u = ru(2,c.rays)-0.5;
        offsets = -bsxfun(@times,[c.azSpread;c.elSpread]/sqrt(2), ...
            sign(u).*log(max(realmin,1-2*abs(u))));
    else
        offsets = bsxfun(@times,[c.azSpread;c.elSpread],rn(2,c.rays));
    end
    azr = az+offsets(1,:);
    elr = min(pi/2,max(-pi/2,el+offsets(2,:)));
    s.rays = steering(azr,elr,ant,c.wavelength);
    diffuseR = (s.rays*s.rays')/c.rays;
else
    s.rays = [];
    diffuseR = eye(m);
end
s.R0 = s.losAmp^2*(s.a0*s.a0')+s.diffuseAmp^2*diffuseR;
s.R0 = (s.R0+s.R0')/2;
end

function a = steering(az,el,ant,wavelength)
wave = (2*pi/wavelength)*[cos(az).*cos(el);sin(az).*cos(el);sin(el)];
a = exp(1i*(ant*wave));
end

function g = pathGain(tx,ht,xy,c,refLoss,exponent)
distance2D = hypot(double(tx(1))-xy(1),double(tx(2))-xy(2));
distance = hypot(distance2D,ht-c.hUT);
if isempty(c.pathGainFcn)
    g = 10^(refLoss/10)*max(1,distance)^(-exponent);
else
    g = c.pathGainFcn(distance,distance2D,c.fc,ht,c.hUT);
    validateattributes(g,{'numeric'},{'scalar','real','finite','nonnegative'});
    g = double(g);
end
end

function same = sameShadowSettings(a,b)
names={'sigmaSF','dCorr','shadowModes','shadowMethod','exactShadowMaxPoints'};
same=true;
for k=1:numel(names)
    if ~isequal(a.(names{k}),b.(names{k})), same=false; return; end
end
end

function sh = shadowGeometry(xy,c,seed)
[sh.xy,~,sh.map] = unique(xy,'rows');
n = size(sh.xy,1);
sh.dCorr = c.dCorr; sh.sigmaDB = c.sigmaSF;
sh.method = c.shadowMethod;
if c.sigmaSF == 0 || n == 0
    sh.method = 'none'; return
elseif c.dCorr == 0
    sh.method = 'independent'; return
elseif isinf(c.dCorr)
    sh.method = 'constant'; return
elseif c.dCorr < 0 || ~isfinite(c.dCorr)
    error('BSAP:ShadowCorrelation','channel.dCorr must be nonnegative.');
end
if strcmp(sh.method,'auto')
    if n <= c.exactShadowMaxPoints, sh.method='exact'; else, sh.method='sos'; end
end
if strcmp(sh.method,'exact')
    dx = bsxfun(@minus,sh.xy(:,1),sh.xy(:,1).');
    dy = bsxfun(@minus,sh.xy(:,2),sh.xy(:,2).');
    covariance = exp(-hypot(dx,dy)/c.dCorr);
    [factor,status] = chol(covariance,'lower');
    jitter = 0;
    while status && jitter < 1e-6
        if jitter == 0, jitter=1e-12; else, jitter=jitter*10; end
        [factor,status] = chol(covariance+jitter*eye(n),'lower');
    end
    if status
        error('BSAP:ShadowFactor','Unable to factor spatial shadowing covariance.');
    end
    sh.factor = factor/sqrt(1+jitter);
    sh.jitter = jitter;
elseif strcmp(sh.method,'sos')
    [~,rn,guard] = bsapChannelRandom(bsapChannelSeed(seed,'shadow-spectrum')); %#ok<NASGU>
    % A 2-D Cauchy spectral vector has characteristic function exp(-d/dCorr).
    numerator = rn(c.shadowModes,2);
    denominator = max(abs(rn(c.shadowModes,1)),realmin);
    sh.omega = bsxfun(@rdivide,numerator,denominator)/c.dCorr;
    sh.nModes = c.shadowModes;
else
    error('BSAP:ShadowMethod','shadowMethod must be auto, exact or sos.');
end
end

function z = castComplex(z,precision)
z = complex(cast(real(z),precision),cast(imag(z),precision));
end

function v = fieldOr(s,name,fallback)
if isstruct(s) && isfield(s,name), v=s.(name); else, v=fallback; end
end

function v = nestedOr(s,parent,name,fallback)
if isstruct(s) && isfield(s,parent) && isfield(s.(parent),name)
    v=s.(parent).(name);
else
    v=fallback;
end
end
