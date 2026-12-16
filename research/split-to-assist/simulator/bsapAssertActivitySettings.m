function bsapAssertActivitySettings(saved,requested,cfg)
%BSAPASSERTACTIVITYSETTINGS Do not relabel equilibria after model changes.
% Plot-only controls may change freely. Activity formulas, endpoint policies,
% and the file-size second moment used by the workload bound require new FPs.
hasUpper=any(strcmp({cfg.activity},'upper'));
savedUpper=setting(saved,'upperBound','load_dependent');
requestedUpper=setting(requested,'upperBound','load_dependent');
if hasUpper && ~strcmp(savedUpper,requestedUpper)
    error('BSAP:UpperModeChanged',...
        'Upper activity option changed. Rerun equilibria and ComputeTargets.');
end
constantOne=any(strcmp({cfg.activity},'one')) || ...
    (hasUpper && strcmp(requestedUpper,'one'));
uniformEligible=constantOne || ...
    (hasUpper && any(strcmp(requestedUpper,{'markov_envelope','markov_rates'})));
if uniformEligible && ~strcmp(setting(saved,'endpointPolicy','physical'),...
        setting(requested,'endpointPolicy','physical'))
    error('BSAP:EndpointPolicyChanged',...
        'Endpoint policy changed. Rerun equilibria and ComputeTargets.');
end
% Older markov_envelope runs could store uniform in params while ignoring
% it in cfg. Check effective metadata too, so those runs cannot be relabeled.
if uniformEligible
    requestedPolicy=setting(requested,'endpointPolicy','physical');
    for k=1:numel(cfg)
        eligible=strcmp(cfg(k).activity,'one') || ...
            (strcmp(cfg(k).activity,'upper') && ...
            any(strcmp(requestedUpper,{'one','markov_envelope','markov_rates'})));
        if ~eligible, continue; end
        actual='physical';
        if isfield(cfg,'endpointPolicy'), actual=cfg(k).endpointPolicy; end
        if ~strcmp(actual,requestedPolicy)
            error('BSAP:EndpointPolicyChanged',...
                'Saved configurations use a different endpoint policy. Rerun equilibria and ComputeTargets.');
        end
    end
end
if hasUpper && strcmp(requestedUpper,'quiet_input')
    assert(isfield(saved,'traffic') && isfield(saved.traffic,'fileDistribution') && ...
        isfield(requested.traffic,'fileDistribution') && ...
        strcmp(saved.traffic.fileDistribution,requested.traffic.fileDistribution), ...
        'BSAP:QuietFileLawChanged','Quiet-input file law changed. Rerun equilibria.');
end
if hasUpper && strcmp(requestedUpper,'workload')
    oldMoment=secondMoment(saved); newMoment=secondMoment(requested);
    if isempty(oldMoment) || ~isequaln(oldMoment,newMoment)
        error('BSAP:FileSecondMomentChanged',...
            'Workload-bound file second moment changed. Rerun equilibria and ComputeTargets.');
    end
end
end

function value=setting(p,name,fallback)
value=fallback;
if isfield(p,'activity') && isfield(p.activity,name)
    value=char(p.activity.(name));
end
end

function value=secondMoment(p)
value=[];
if isfield(p,'traffic') && isfield(p.traffic,'fileSecondMomentBits2')
    value=p.traffic.fileSecondMomentBits2;
end
end
