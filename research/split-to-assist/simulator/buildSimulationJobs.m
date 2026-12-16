function [deployments,jobs] = buildSimulationJobs(p)
%BUILDSIMULATIONJOBS Flat independent layout jobs followed by flat UE jobs.
% BS geometry/AP graphs are frozen before equilibrium or omega evaluation.
% There is no nested parallelism. Worker outputs keep deterministic indices.
densities=p.ap.meanPerEdge(:)';
if ~isempty(p.ap.lambda), densities=p.ap.lambda; end
D=numel(densities); B=p.nRealBS; R=p.nRealUE;
if isempty(p.ap.referenceMeanEdgeLength)
    % An intensity calibration reference, not a claim about finite/hard-core
    % edge lengths. Supply your own reference length or ap.lambda if desired.
    referenceLength=2/(3*sqrt(p.lambda_BS));
else
    referenceLength=p.ap.referenceMeanEdgeLength;
end
cacheDir=fullfile(p.save.directory,'channel_cache');
runDir=fullfile(p.save.directory,'equilibria');
if ~exist(cacheDir,'dir'), mkdir(cacheDir); end
if ~exist(runDir,'dir'), mkdir(runDir); end
[densityIndex,bsIndex]=ndgrid(1:D,1:B);
layoutD=densityIndex(:); layoutB=bsIndex(:);
layouts=cell(D*B,1);
parallel=canUseParallel(p.compute.parallel);
if parallel
    parfor j=1:numel(layouts)
        layouts{j}=makeLayout(p,densities,referenceLength,layoutD(j),layoutB(j));
    end
else
    for j=1:numel(layouts)
        layouts{j}=makeLayout(p,densities,referenceLength,layoutD(j),layoutB(j));
    end
end
deployments=reshape(layouts,D,B);
% Preserve historical job ordering: density, then BS, then UE index fastest.
[ueIndex,bsIndex,densityIndex]=ndgrid(1:R,1:B,1:D);
jobR=ueIndex(:); jobB=bsIndex(:); jobD=densityIndex(:);
jobCells=cell(D*B*R,1);
if parallel
    parfor j=1:numel(jobCells)
        pd=densityParams(p,densities,referenceLength,jobD(j));
        net=deployments{jobD(j),jobB(j)};
        jobCells{j}=makeUEJob(net,pd,jobD(j),jobB(j),jobR(j),cacheDir,runDir);
    end
else
    for j=1:numel(jobCells)
        pd=densityParams(p,densities,referenceLength,jobD(j));
        net=deployments{jobD(j),jobB(j)};
        jobCells{j}=makeUEJob(net,pd,jobD(j),jobB(j),jobR(j),cacheDir,runDir);
    end
end
jobs=vertcat(jobCells{:});
end

function pd=densityParams(p,densities,referenceLength,d)
pd=p; pd.ap.referenceMeanEdgeLength=referenceLength;
if isempty(p.ap.lambda), pd.ap.meanPerEdge=densities(d); end
end

function net=makeLayout(p,densities,referenceLength,d,b)
pd=densityParams(p,densities,referenceLength,d);
net=buildDeployment(pd,b); net.densityIndex=d; net.densityValue=densities(d);
if p.compute.verbose
    fprintf(['Deployment d%d b%d: %d BS, %d/%d AP retained, ' ...
        'realized AP/edge %.2f, candidate mean %.2f, minimum distance %.1f m\n'],...
        d,b,net.nBS,net.nAP,net.nCandidateAP,net.realizedAPPerEdge, ...
        net.meanAPPerEdge,net.apMinDistance);
end
end

function job=makeUEJob(net,p,d,b,r,cacheDir,runDir)
u=generateUEs(net,p,r);
stem=sprintf('d%02d_b%04d_u%04d.mat',d,b,r);
job=struct('density',d,'bs',b,'ueRealization',r,'ue',u,...
    'cacheFile',fullfile(cacheDir,stem),'resultFile',fullfile(runDir,stem));
end
