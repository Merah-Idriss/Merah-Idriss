function tests_channel_cache(includeParallel)
%TESTS_CHANNEL_CACHE Callback identities never decide channel compatibility.
% Optional true also runs the original failure path on actual MATLAB workers.
if nargin<1, includeParallel=false; end
[net,ue,p]=inputs;
baseline=channelCacheSignature(net,ue,p);
assert(~containsHandle(baseline),'Cache signatures must contain only data.');
% Conditional-activity closures affect equilibria, never the physical base.
markov=p; markov.activity.upperBound='markov';
assert(isequaln(baseline,channelCacheSignature(net,ue,markov)));
% Error scaling is applied after loading raw H0/E, so old caches stay usable.
relative=p; relative.channel.csiErrorScaling='relative';
relative.ap.channel.csiErrorScaling='relative';
assert(isequaln(baseline,channelCacheSignature(net,ue,relative)));
legacy=p; legacy.channel=rmfield(legacy.channel,'csiErrorScaling');
assert(isequaln(baseline,channelCacheSignature(net,ue,legacy)));

% Save/load round trip and independently reconstructed 3GPP callbacks.
file=[tempname '.mat']; cleanup=onCleanup(@()delete(file)); %#ok<NASGU>
signature=baseline; save(file,'signature','-v7');
loaded=load(file,'signature');
[~,~,again]=inputs;
assert(isequaln(loaded.signature,channelCacheSignature(net,ue,again)),...
    'Equivalent anonymous callbacks rejected after MAT round trip.');
assert(all(baseline.callbackSamples.losProbability{1}(1)==1));
assert(isequal(baseline.callbackSamples.losProbability{1},...
    arrayfun(p.bs.channel.losProbability,[0;100;40])));

% Same expression, DIFFERENT frozen constants must invalidate the cache.
changed=p; changed.bs.channel.losProbability=decay(100);
first=channelCacheSignature(net,ue,changed);
changed.bs.channel.losProbability=decay(200);
assert(~isequaln(first,channelCacheSignature(net,ue,changed)));
changed.bs.channel.losProbability=decay(100);
assert(isequaln(first,channelCacheSignature(net,ue,changed)));

% A change only at a covariance-map location cannot be missed.
changed=p; changed.bs.channel.losProbability=localChange(false);
first=channelCacheSignature(net,ue,changed);
changed.bs.channel.losProbability=localChange(true);
assert(~isequaln(first,channelCacheSignature(net,ue,changed)));

% Path-gain captures, common callbacks, and AP overrides are covered too.
changed=p; changed.ap.channel.pathGainFcn=pathLaw(1e-7);
first=channelCacheSignature(net,ue,changed);
changed.ap.channel.pathGainFcn=pathLaw(2e-7);
assert(~isequaln(first,channelCacheSignature(net,ue,changed)));
changed.ap.channel.pathGainFcn=pathLaw(1e-7);
assert(isequaln(first,channelCacheSignature(net,ue,changed)));
common=p; common.bs.channel=struct; common.ap.channel=struct;
common.channel.losProbability=decay(100);
first=channelCacheSignature(net,ue,common);
common.channel.losProbability=decay(200);
assert(~isequaln(first,channelCacheSignature(net,ue,common)));
before=rng; channelCacheSignature(net,ue,p); assert(isequal(before,rng));

% Existing physical compatibility checks remain active.
changed=p; changed.bs.MH=changed.bs.MH+1;
assert(~isequaln(baseline,channelCacheSignature(net,ue,changed)));
changed=p; changed.f_c=changed.f_c*1.1;
assert(~isequaln(baseline,channelCacheSignature(net,ue,changed)));
changed=p; changed.N_MC=changed.N_MC+1;
assert(~isequaln(baseline,channelCacheSignature(net,ue,changed)));
changedUE=ue; changedUE.xy(2,1)=101;
assert(~isequaln(baseline,channelCacheSignature(net,changedUE,p)));
changedNet=net; changedNet.txHeight(1)=25;
assert(~isequaln(baseline,channelCacheSignature(changedNet,ue,p)));

% Exercise REAL preparation/reuse and runEquilibria with LoS function handles.
directory=tempname; mkdir(directory);
cleanupDirectory=onCleanup(@()rmdir(directory,'s')); %#ok<NASGU>
job=struct('density',1,'bs',1,'ueRealization',1,'ue',ue,...
    'cacheFile',fullfile(directory,'channels.mat'),...
    'resultFile',fullfile(directory,'result.mat'));
p.precoders={'MF','statistical'}; p.activities={'upper','zero','marginal','lower'};
p.omega=[0 .25 .5 1]; p.traffic.rho_d=1e-6;
p.fp.maxIterations=100; p.metrics.aggregateSINRWeighting='fractions';
prepareChannelCaches({net},job,p);
% A sentinel proves reuse without relying on coarse filesystem timestamps.
sentinel=731; save(job.cacheFile,'sentinel','-append','-v7');
prepareChannelCaches({net},job,p);
cached=load(job.cacheFile,'sentinel','signature');
assert(isfield(cached,'sentinel') && cached.sentinel==sentinel);
markov=p; markov.activity.upperBound='markov';
prepareChannelCaches({net},job,markov);
cached=load(job.cacheFile,'sentinel','signature');
assert(isfield(cached,'sentinel') && cached.sentinel==sentinel,...
    'Selecting the Markov upper must reuse the existing channel cache.');
if exist('OCTAVE_VERSION','builtin')
    % Octave cannot write function handles inside summary.params to MAT-v7.
    % Exercise the unchanged PHY/solver with the cached LoS channels in RAM.
    cached=load(job.cacheFile,'base');
    ch=shadowingRealization(net,ue,cached.base,p,1);
    sol=FixedPointIterations(net,ue,ch,p,makeConfigurations(p));
    assert(all(sol.converged) && all(sol.feasible));
else
    manifest=runEquilibria({net},job,p,makeConfigurations(p));
    result=load(manifest.resultFile,'summary');
    assert(all(result.summary.converged) && all(result.summary.feasible));
end
changed=p; changed.ap.channel.losProbability=decay(25);
failed=false;
try
    runEquilibria({net},job,changed,makeConfigurations(changed));
catch problem
    failed=~isempty(strfind(problem.message,'Channel cache is stale')); %#ok<STREMP>
end
assert(failed,'Changed LoS law must still reject old channels.');

if exist('OCTAVE_VERSION','builtin')
    % Also verify the complete on-disk job path with supported numeric LoS
    % parameters. MATLAB takes the anonymous-callback job path above instead.
    scalar=p; scalar.bs.channel.losProbability=1;
    scalar.ap.channel.losProbability=0.5;
    prepareChannelCaches({net},job,scalar);
    manifest=runEquilibria({net},job,scalar,makeConfigurations(scalar));
    result=load(manifest.resultFile,'summary');
    assert(all(result.summary.converged) && all(result.summary.feasible));
end

if includeParallel
    assert(canUseParallel(true),'Parallel Computing Toolbox is required.');
    p.compute.parallel=true;
    jobs=repmat(job,2,1);
    jobs(2).cacheFile=fullfile(directory,'channels2.mat');
    jobs(2).resultFile=fullfile(directory,'result2.mat');
    prepareChannelCaches({net},jobs,p);
    runEquilibria({net},jobs,p,makeConfigurations(p));
end
fprintf('tests_channel_cache passed (callback round trips, captures, stale checks, real solves).\n');
end

function [net,ue,p]=inputs
p=defaultParams('smoke'); p.compute.parallel=false; p.N_MC=2;
p.bs.MH=1; p.bs.MV=1; p.ap.MH=1; p.ap.MV=1;
p.channel.sigmaSF=0; p.channel.useLOSProbability=true;
p.channel.losProbability=[];
p.bs.channel.losProbability=@(d2)18./max(d2,18)+...
    (1-18./max(d2,18)).*exp(-d2./63);
p.ap.channel.losProbability=@(d2)18./max(d2,18)+...
    (1-18./max(d2,18)).*exp(-d2./36);
net=struct('id',1,'nBS',1,'nAP',1,'txXY',[0 0;20 0],...
    'txHeight',[p.h_BS;p.h_AP],'txPower',[p.bs.powerW;p.ap.powerW],...
    'txM',[1;1],'isBS',[true;false],'correction',1,...
    'lambdaAP',0.1,'meanAPPerEdge',2,...
    'grid',struct('xy',[40 0],'area',1,'bs',1,'ap',1));
ue=struct('n',2,'xy',[0 0;100 0],'bs',[1;1],'ap',[1;0],...
    'areaWeight',[1;1],'observe',[true;true],'isPopulation',[true;true],...
    'realization',1);
end

function callback=decay(scale)
callback=@(d2)exp(-d2./scale);
end

function callback=localChange(change)
callback=@(d2)0.5-0.1*change*(d2==40);
end

function callback=pathLaw(scale)
callback=@(d3,d2,fc,ht,hu)scale./max(d3,1).^3;
end

function found=containsHandle(value)
found=isa(value,'function_handle');
if isstruct(value)
    names=fieldnames(value);
    for k=1:numel(value)
        for j=1:numel(names)
            if containsHandle(value(k).(names{j})), found=true; return; end
        end
    end
elseif iscell(value)
    for k=1:numel(value)
        if containsHandle(value{k}), found=true; return; end
    end
end
end
