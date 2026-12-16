function signature = channelCacheSignature(net,ue,p)
%CHANNELCACHESIGNATURE Refuse stale cache after geometry/channel edits.
% Never save raw callback handles in the signature: equal anonymous formulas
% can have different handle identities after MAT-file or worker transfers.
% Formula text plus callback outputs on ALL actual UE/covariance-grid links
% detects changed laws and captured constants without inspecting workspaces.
signature=struct('codeVersion','BSAP2027-cache-v2','seed',p.seed,'channel',p.channel,...
    'N_MC',p.N_MC,'precision',p.compute.precision,'fc',p.f_c,'hUE',p.h_UT,...
    'bsArray',p.bs,'apArray',p.ap,'txXY',net.txXY,'txHeight',net.txHeight,...
    'gridXY',net.grid.xy,'ueXY',ue.xy,'netID',net.id,'ueRealization',ue.realization);
% This setting is applied in shadowingRealization only. The cached H0, E,
% R0, grid statistics, and shadow generators are identical for both modes.
% Removing it also permits reuse of pre-option cache-v2 signatures.
signature.channel=withoutErrorScaling(signature.channel);
for kind={'bsArray','apArray'}
    if isfield(signature.(kind{1}),'channel')
        signature.(kind{1}).channel=withoutErrorScaling(signature.(kind{1}).channel);
    end
end
signature=callbackDefinitions(signature);
signature.callbackSamples=callbackSamples(net,ue,p);
end

function c=withoutErrorScaling(c)
if isfield(c,'csiErrorScaling'), c=rmfield(c,'csiErrorScaling'); end
end

function value=callbackDefinitions(value)
% Public func2str is stable across save/load and independent handle creation.
% Captured values are accounted for by callbackSamples, not by formula alone.
if isa(value,'function_handle')
    value=struct('callbackFormula',func2str(value));
elseif isstruct(value)
    value=orderfields(value);
    names=fieldnames(value);
    for k=1:numel(value)
        for j=1:numel(names)
            value(k).(names{j})=callbackDefinitions(value(k).(names{j}));
        end
    end
elseif iscell(value)
    for k=1:numel(value), value{k}=callbackDefinitions(value{k}); end
end
end

function samples=callbackSamples(net,ue,p)
% Only channel callbacks affect the stored base. Evaluate the same scalar
% distances/arguments used by ChannelGen, including nonobserved quadrature UEs.
% No representative-distance subsampling: a change at ANY stored link matters.
T=numel(net.isBS);
samples=struct('losProbability',{cell(T,1)},'pathGain',{cell(T,1)});
xy=[double(ue.xy);double(net.grid.xy)];
previous=rng;
restore=onCleanup(@()rng(previous)); %#ok<NASGU>
for t=1:T
    c=channelParameters(p,net.isBS(t));
    useLOS=isfield(c,'useLOSProbability') && c.useLOSProbability && ...
        isfield(c,'losProbability') && isa(c.losProbability,'function_handle');
    usePath=isfield(c,'pathGainFcn') && isa(c.pathGainFcn,'function_handle');
    if ~useLOS && ~usePath, continue; end
    d2=hypot(double(net.txXY(t,1))-xy(:,1),double(net.txXY(t,2))-xy(:,2));
    ht=double(net.txHeight(t));
    if useLOS
        callback=c.losProbability;
        % Scalar evaluation also accepts valid nonvectorized LoS callbacks.
        values=arrayfun(@(d)callback(d),d2);
        validateattributes(values,{'numeric'},{'real','finite','>=',0,'<=',1});
        samples.losProbability{t}=values;
    end
    if usePath
        callback=c.pathGainFcn;
        d3=hypot(d2,ht-p.h_UT);
        values=arrayfun(@(r,d)callback(r,d,p.f_c,ht,p.h_UT),d3,d2);
        validateattributes(values,{'numeric'},{'real','finite','nonnegative'});
        samples.pathGain{t}=double(values);
    end
end
end
