function ch = shadowingRealization(net,ue,base,p,k)
%SHADOWINGREALIZATION One spatially correlated field on UE AND grid points.
% k changes shadowing only: H0, frozen rays/K and estimation noise are reused.
% Shadow fields of different TXs are independent.  Exact fields use the
% exponential covariance; large cases use a Gaussian Fourier-feature field
% approximating it.  Duplicate UE/grid coordinates get IDENTICAL shadowing.
% csiErrorScaling='relative': Hhat=sqrt(g)*(sqrt(1-kappa^2)*H0+kappa*E).
% 'absolute' retains Hhat=sqrt(1-kappa^2)*H+kappa*E. E~CN(0,I).
% g includes path loss AND shadowing. Estimated grid covariances use the
% same convention. Missing settings retain the previous absolute convention.

nt = size(net.txXY,1);
nu = size(ue.xy,1);
ng = size(base.gridPathGain,2);
if nu ~= base.shadow.nUE || ng ~= base.shadow.nGrid
    error('BSAP:ShadowLocations','Channel base and UE/grid locations differ.');
end
precision = base.precision;
check = base.shadow;
if ~isequal(double(ue.xy),check.xy(check.map(1:nu),:))
    error('BSAP:ShadowLocations','UE coordinates changed after ChannelGen.');
end
if ng > 0 && ~isequal(double(net.grid.xy),check.xy(check.map(nu+1:nu+ng),:))
    error('BSAP:ShadowLocations','Grid coordinates changed after ChannelGen.');
end
block = nestedOr(p,'compute','shadowBlockPoints',512);
validateattributes(block,{'numeric'},{'scalar','integer','positive'});

ch.H = cell(nt,1); ch.Hhat = cell(nt,1); ch.RhatGrid = cell(nt,1);
ch.shadowDB = zeros(nt,nu); ch.gridShadowDB = zeros(nt,ng);
ch.lsf = zeros(nt,nu); ch.gridLSF = zeros(nt,ng);
ch.shadowMethod = base.shadow.method; ch.shadowMethodByTX = cell(nt,1);
if ~strcmp(base.shadowBS.method,base.shadowAP.method), ch.shadowMethod='mixed'; end
ch.kappa = zeros(nt,1); ch.shadowRealization = k;
ch.csiErrorScaling = cell(nt,1);
ch.seed = bsapChannelSeed(base.seed,'shadowing',k);
for t = 1:nt
    if net.isBS(t)
        sh=base.shadowBS; kind='bs';
    else
        sh=base.shadowAP; kind='ap';
    end
    nunique=size(sh.xy,1);
    kappa=nestedOr(p,'channel','kappa',base.kappa(t));
    if isfield(p,kind) && isfield(p.(kind),'channel') && isfield(p.(kind).channel,'kappa')
        kappa=p.(kind).channel.kappa;
    end
    validateattributes(kappa,{'numeric'},{'scalar','>=',0,'<=',1,'finite'});
    settings=channelParameters(p,kind);
    errorScaling='absolute';
    if isfield(settings,'csiErrorScaling') && ~isempty(settings.csiErrorScaling)
        errorScaling=lower(char(settings.csiErrorScaling));
    end
    assert(ismember(errorScaling,{'relative','absolute'}),...
        'csiErrorScaling must be relative or absolute.');
    relativeError=strcmp(errorScaling,'relative');
    ch.kappa(t)=kappa;
    ch.csiErrorScaling{t}=errorScaling;
    ch.shadowMethodByTX{t}=sh.method;
    [~,rn,guard] = bsapChannelRandom(bsapChannelSeed(ch.seed,'tx',t)); %#ok<NASGU>
    switch sh.method
        case 'none'
            values = zeros(nunique,1);
        case 'constant'
            values = sh.sigmaDB*rn(1,1)*ones(nunique,1);
        case 'independent'
            values = sh.sigmaDB*rn(nunique,1);
        case 'exact'
            values = sh.sigmaDB*(sh.factor*rn(nunique,1));
        case 'sos'
            cosineWeight = rn(sh.nModes,1);
            sineWeight = rn(sh.nModes,1);
            values = zeros(nunique,1);
            for first = 1:block:nunique
                last = min(nunique,first+block-1);
                phase = sh.xy(first:last,:)*sh.omega.';
                values(first:last) = (sh.sigmaDB/sqrt(sh.nModes))* ...
                    (cos(phase)*cosineWeight+sin(phase)*sineWeight);
            end
        otherwise
            error('BSAP:ShadowMethod','Unknown cached shadow-field method.');
    end
    allDB = values(sh.map);
    ch.shadowDB(t,:) = reshape(allDB(1:nu),1,nu);
    ch.gridShadowDB(t,:) = reshape(allDB(nu+1:nu+ng),1,ng);
    ch.lsf(t,:) = base.pathGain(t,:).*10.^(ch.shadowDB(t,:)/10);
    ch.gridLSF(t,:) = base.gridPathGain(t,:).*10.^(ch.gridShadowDB(t,:)/10);
    scale = cast(reshape(sqrt(ch.lsf(t,:)),1,nu,1),precision);
    ch.H{t} = bsxfun(@times,base.H0{t},scale);
    if kappa==0
        ch.Hhat{t}=ch.H{t};
    else
        errorNoise=base.E{t};
        if relativeError, errorNoise=bsxfun(@times,errorNoise,scale); end
        ch.Hhat{t}=sqrt(1-kappa^2)*ch.H{t}+kappa*errorNoise;
    end
    m = size(base.gridR0{t},1);
    if ng>0
        weight = reshape(cast((1-kappa^2)*ch.gridLSF(t,:),precision),1,1,ng);
        ch.RhatGrid{t} = bsxfun(@times,base.gridR0{t},weight);
        if kappa~=0
            variance=cast(kappa^2,precision);
            if relativeError, variance=cast(kappa^2*ch.gridLSF(t,:),precision); end
            % Add diagonal noise to all pages without another M-by-M-by-G array.
            diagonal=bsxfun(@plus,(1:m+1:m*m)',(0:ng-1)*(m*m));
            existing=reshape(ch.RhatGrid{t}(diagonal),m,ng);
            updated=bsxfun(@plus,existing,variance);
            ch.RhatGrid{t}(diagonal(:))=updated(:);
        end
    else
        ch.RhatGrid{t} = complex(zeros(m,m,0,precision));
    end
    clear guard
end
end

function v = nestedOr(s,parent,name,fallback)
if isfield(s,parent) && isfield(s.(parent),name)
    v=s.(parent).(name);
else
    v=fallback;
end
end
