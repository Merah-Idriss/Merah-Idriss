function prepareChannelCaches(deployments,jobs,p)
%PREPARECHANNELCACHES Disk caches bound memory across many UE/BS realizations.
% Each worker writes its own job file. Shadow fields reuse the same H0 and E.
if canUseParallel(p.compute.parallel)
    parfor j=1:numel(jobs)
        prepareOne(deployments{jobs(j).density,jobs(j).bs},jobs(j),p);
    end
else
    for j=1:numel(jobs)
        prepareOne(deployments{jobs(j).density,jobs(j).bs},jobs(j),p);
    end
end
end

function prepareOne(net,job,p)
signature=channelCacheSignature(net,job.ue,p);
if exist(job.cacheFile,'file')
    saved=load(job.cacheFile,'signature');
    if isfield(saved,'signature') && isequaln(saved.signature,signature)
        if p.compute.verbose, fprintf('Reusing channels: %s\n',job.cacheFile); end
        return
    end
end
base=ChannelGen(net,job.ue,p);
if base.estimatedBytes>1.7*1024^3
    if exist('OCTAVE_VERSION','builtin')
        error('BSAP:CacheSize','Cache too large for portable MAT format; reduce MC/grid count.');
    else
        save(job.cacheFile,'base','signature','-v7.3');
    end
else
    save(job.cacheFile,'base','signature','-v7');
end
if p.compute.verbose, fprintf('Generated channels: %s\n',job.cacheFile); end
end
