function tests_ap_placement()
%TESTS_AP_PLACEMENT Boundary support, global spacing and unchanged BS geometry.
root=fileparts(fileparts(mfilename('fullpath'))); addpath(root);
old=rng; restore=onCleanup(@()rng(old)); %#ok<NASGU>

% An explicit cell has a real edge with a padded owner at x=3. The old
% inner-inner-only selection returned no edges for this one-explicit-BS case.
edges=bsapSharedEdges([0 0;6 0],1,10);
assert(isequal(edges.bs,[1 0]) && isequal(edges.bsGlobal,[1 2]));
assert(isequal(edges.length,10));
assert(max(abs([edges.p1(1,1),edges.p2(1,1)]-3))<1e-12);
assert(isequal(sort([edges.p1(1,2),edges.p2(1,2)]),[-5 5]));
assert(isempty(bsapSharedEdges([0 0],1,10).length));
% Two genuine edges meet at (3,3); no rectangle sides are generated.
junction=bsapSharedEdges([0 0;6 0;0 6],1,10);
assert(numel(junction.length)==2 && all(junction.length==8));
assert(all(junction.bs(:,1)==1) && all(junction.bs(:,2)==0));
innerPair=bsapSharedEdges([-1 0;1 0],[1;2],10);
assert(numel(innerPair.length)==1 && isequal(innerPair.bs,[1 2]));

% A deliberately dense two-edge junction exercises spacing ACROSS edges.
state=rng;
[raw,rawEdge,rawInfo]=bsapSampleEdgeAPs(junction,20,0,173,211);
assert(isequal(state,rng));
[xy,edge,info]=bsapSampleEdgeAPs(junction,20,1.5,173,211);
assert(isequal(state,rng));
[again,againEdge,againInfo]=bsapSampleEdgeAPs(junction,20,1.5,173,211);
assert(isequal(xy,again) && isequal(edge,againEdge) && isequal(info,againInfo));
assert(size(xy,1)<size(raw,1) && size(xy,1)>1);
assert(isequal(xy,raw(info.retainedCandidateIndex,:)));
assert(isequal(edge,rawEdge(info.retainedCandidateIndex)));
assert(info.candidateCount==size(raw,1) && sum(info.retainedEdgeCounts)==size(xy,1));
assert(isequal(info.candidateEdgeCounts,rawInfo.candidateEdgeCounts));
distance=hypot(xy(:,1)-xy(:,1).',xy(:,2)-xy(:,2).');
distance(1:size(distance,1)+1:end)=Inf;
assert(all(distance(:)>=1.5-1e-12));
assert(any(edge==1) && any(edge==2));
% Every rejected candidate has a retained neighbor closer than the minimum:
% random sequential thinning leaves no needless gaps in the candidate set.
discarded=true(size(raw,1),1); discarded(info.retainedCandidateIndex)=false;
d=hypot(raw(discarded,1)-xy(:,1).',raw(discarded,2)-xy(:,2).');
assert(all(min(d,[],2)<1.5));
[none,noneEdge,zeroInfo]=bsapSampleEdgeAPs(junction,0,1.5,173,211);
assert(isempty(none) && isempty(noneEdge) && zeroInfo.candidateCount==0);
empty=bsapSharedEdges([0 0],1,10);
[none,~,zeroInfo]=bsapSampleEdgeAPs(empty,20,1.5,173,211);
assert(isempty(none) && isempty(zeroInfo.retainedEdgeCounts));

ap.rAdmission=120; ap.minDistanceFactor=.75; ap.minDistance=[];
assert(bsapAPMinDistance(ap)==90);
ap.minDistanceFactor=.5; assert(bsapAPMinDistance(ap)==60);
ap.minDistance=47; assert(bsapAPMinDistance(ap)==47);
ap.minDistance=0; assert(bsapAPMinDistance(ap)==0);
ap=rmfield(ap,{'minDistance','minDistanceFactor'});
assert(bsapAPMinDistance(ap)==0); % Old saved parameter structs
for bad={-1,NaN,[1 2]}
    ap.minDistance=bad{1}; failed=false;
    try, bsapAPMinDistance(ap); catch, failed=true; end
    assert(failed);
end

ids={'BSAP:ObservationCoverage','BSAP:ObservationAPMargin'};
for k=1:numel(ids)
    states(k)=warning('query',ids{k}); %#ok<AGROW>
    warning('off',ids{k});
end
restoreWarnings=onCleanup(@() restoreWarningStates(states)); %#ok<NASGU>
p=defaultParams('smoke'); p.geometry.backend='icc2026_portable';
p.covGridSpacing=400; p.ap.meanPerEdge=2; p.ap.lambda=.02;
p.ap.minDistanceFactor=.75; p.ap.minDistance=[];
net=buildDeployment(p,1);
pZero=p; pZero.ap.minDistanceFactor=0;
unspaced=buildDeployment(pZero,1);
% Spacing changes APs only: every supplied ICC BS/tessellation object stays.
fields={'BS_locs','BS_all','idx_inner','VorIn','VorExp','bsGlobal', ...
    'bsAllXY','bsXY','cellsFull','cellsClip','areaFull','areaClip','correction','edges'};
for k=1:numel(fields), assert(isequaln(net.(fields{k}),unspaced.(fields{k}))); end
assert(net.nAP<unspaced.nAP && net.nCandidateAP==unspaced.nAP);
assert(isequal(net.apXY,unspaced.apXY(net.apRetainedCandidateIndex,:)));
assert(any(net.edges.bs(:,2)==0),'No inner-padded edge was retained.');
assert(any(net.apAdjacentBS(:,2)==0),'No boundary AP was sampled.');
assert(isequal(net.apAdjacentGlobalBS,net.edges.bsGlobal(net.apEdge,:)));
assert(sum(net.apEdgeCounts)==net.nAP && sum(net.apCandidateEdgeCounts)==net.nCandidateAP);
distance=hypot(net.apXY(:,1)-net.apXY(:,1).',net.apXY(:,2)-net.apXY(:,2).');
distance(1:net.nAP+1:end)=Inf;
assert(all(distance(:)>=90-1e-9));
assert(strcmp(net.apPointProcess,'random_sequential_hard_core'));
assert(strcmp(unspaced.apPointProcess,'edge_ppp'));
pHalf=p; pHalf.ap.minDistanceFactor=.5;
half=buildDeployment(pHalf,1); assert(half.apMinDistance==60);
pAbsolute=p; pAbsolute.ap.minDistance=47;
absolute=buildDeployment(pAbsolute,1); assert(absolute.apMinDistance==47);

% A 0 local padded-owner sentinel cannot turn into a fictitious UE owner.
toy.nAP=1; toy.apXY=[3 0]; toy.apAdjacentBS=[1 0];
p.ap.rAdmission=2;
[selected,admitted]=bsapAssignAP(toy,[2.5 0;3.5 0],[1;0],p,3);
assert(isequal(selected,[1;0]) && isequal(full(admitted),[1 0]));
fprintf('AP boundary support, global spacing and BS-preservation checks passed.\n');
end

function restoreWarningStates(states)
for k=1:numel(states), warning(states(k).state,states(k).identifier); end
end
