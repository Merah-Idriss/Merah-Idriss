function gain = bsapPathGain(d3,d2,p,type)
%BSAPPATHGAIN Nominal BS/AP power gain, with per-type channel overrides.
%   gain=bsapPathGain(d3,d2,p,'AP') uses 3D and horizontal distances [m].
%   Global p.channel.nu/refLossDB/pathGainFcn may be overridden by fields
%   in p.ap.channel (or p.bs.channel). nu/refLossDB may be scalars or a
%   two-element [BS AP] pair. refLossDB is a power gain in dB, as in the
%   existing channel model. Without a callback:
%       gain=10^(refLossDB/10)*max(1,d3).^(-nu).
%   A vectorized callback @(d3,d2,fc,hTX,hUE) returns linear power gain.
%   Scalar callback output is allowed for a constant-gain model. Shadowing
%   and antenna beamforming gains are not included here.
validateattributes(d3,{'numeric'},{'real','finite','nonnegative'});
validateattributes(d2,{'numeric'},{'real','finite','nonnegative'});
if isscalar(d3) && ~isscalar(d2)
    d3=repmat(d3,size(d2));
elseif isscalar(d2) && ~isscalar(d3)
    d2=repmat(d2,size(d3));
elseif ~isequal(size(d3),size(d2))
    error('BSAP:PathGainShape','d3 and d2 must have matching sizes or be scalar.');
end
kind=lower(char(type));
switch kind
    case 'bs', index=1; height=p.h_BS;
    case 'ap', index=2; height=p.h_AP;
    otherwise, error('BSAP:PathGainType','type must be BS or AP.');
end
channel=struct();
if isfield(p,'channel') && isstruct(p.channel), channel=p.channel; end
if isfield(p,kind) && isfield(p.(kind),'channel') && isstruct(p.(kind).channel)
    override=p.(kind).channel;
    names=fieldnames(override);
    for k=1:numel(names)
        if ~isempty(override.(names{k})), channel.(names{k})=override.(names{k}); end
    end
end
if isfield(channel,'pathGainFcn') && ~isempty(channel.pathGainFcn)
    if ~isa(channel.pathGainFcn,'function_handle')
        error('BSAP:PathGainCallback','pathGainFcn must be a function handle.');
    end
    gain=channel.pathGainFcn(d3,d2,p.f_c,height,p.h_UT);
    if isscalar(gain) && ~isscalar(d3), gain=repmat(gain,size(d3)); end
    if ~isequal(size(gain),size(d3))
        error('BSAP:PathGainCallbackShape', ...
            'pathGainFcn must return one power gain per distance (or a scalar).');
    end
else
    if ~isfield(channel,'nu') || ~isfield(channel,'refLossDB')
        error('BSAP:PathGainParameters','Supply channel.nu and channel.refLossDB or pathGainFcn.');
    end
    exponent=typeValue(channel.nu,index,'nu');
    reference=typeValue(channel.refLossDB,index,'refLossDB');
    if exponent<=0, error('BSAP:PathGainExponent','Pathloss exponent must be positive.'); end
    gain=10^(reference/10)*max(1,double(d3)).^(-exponent);
end
validateattributes(gain,{'numeric'},{'real','finite','nonnegative'});
gain=double(gain);
end

function value=typeValue(values,index,name)
validateattributes(values,{'numeric'},{'real','finite','vector','nonempty'});
if isscalar(values)
    value=double(values);
elseif numel(values)==2
    value=double(values(index));
else
    error('BSAP:PathGainParameterShape','%s must be scalar or a [BS AP] pair.',name);
end
end
