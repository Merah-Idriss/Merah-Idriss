function cfg = makeConfigurations(p)
%MAKECONFIGURATIONS Omega changes fastest; K=20*2*4 with default selections.
% mode selects beam/scheduling gains; fractions always follow cfg.omega.
% The uniform policy keeps interior gains for constant one and Markov envelopes,
% including at zero fractions. It does not create extra queue traffic.
endpointPolicy='physical';
upperMode='load_dependent';
if isfield(p,'activity')
    if isfield(p.activity,'endpointPolicy')
        endpointPolicy=char(p.activity.endpointPolicy);
    end
    if isfield(p.activity,'upperBound')
        upperMode=char(p.activity.upperBound);
    end
end
[iw,ip,ia] = ndgrid(1:numel(p.omega),1:numel(p.precoders),1:numel(p.activities));
K=numel(iw);
cfg=repmat(struct('index',0,'omegaIndex',0,'precoderIndex',0,...
    'activityIndex',0,'omega',0,'precoder','','activity','','mode',0,...
    'physicalMode',0,'endpointPolicy','physical'),K,1);
for k=1:K
    w=p.omega(iw(k));
    if w==0, mode=1; elseif w==1, mode=3; else, mode=2; end
    physicalMode=mode;
    activity=p.activities{ia(k)};
    constantOne=strcmp(activity,'one') || ...
        (strcmp(activity,'upper') && strcmp(upperMode,'one'));
    uniformEligible=constantOne || ...
        (strcmp(activity,'upper') && any(strcmp(upperMode,{'markov_envelope','markov_rates'})));
    effectivePolicy='physical';
    if strcmp(endpointPolicy,'uniform') && uniformEligible
        mode=2;
        effectivePolicy='uniform';
    end
    cfg(k)=struct('index',k,'omegaIndex',iw(k),'precoderIndex',ip(k),...
        'activityIndex',ia(k),'omega',w,'precoder',p.precoders{ip(k)},...
        'activity',activity,'mode',mode,'physicalMode',physicalMode,...
        'endpointPolicy',effectivePolicy);
end
end
