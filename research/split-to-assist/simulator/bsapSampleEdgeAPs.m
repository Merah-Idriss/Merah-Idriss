function [xy,edge,info] = bsapSampleEdgeAPs(edges,lambda,minDistance,candidateSeed,spacingSeed)
%BSAPSAMPLEEDGEAPS Edge PPP candidates followed by random sequential thinning.
% Separation is Euclidean across ALL edges, including neighboring edges at
% vertices. No candidate is moved, and no rectangular edge is manufactured.
% With minDistance=0 this returns the unthinned independent edge PPP.
validateattributes(lambda,{'numeric'},{'real','finite','scalar','nonnegative'});
validateattributes(minDistance,{'numeric'},{'real','finite','scalar','nonnegative'});
previous = rng;
restore = onCleanup(@() rng(previous)); %#ok<NASGU>
rng(candidateSeed,'twister');
counts = bsapPoisson(lambda*edges.length(:));
edge = zeros(0,1);
if any(counts)
    edge = repelem((1:numel(edges.length)).',counts);
end
position = rand(sum(counts),1);
xy = edges.p1(edge,:)+bsxfun(@times,position,edges.p2(edge,:)-edges.p1(edge,:));
n = size(xy,1);
keep = true(n,1);
if minDistance>0 && n>1
    rng(spacingSeed,'twister');
    order = randperm(n);
    available = true(n,1);
    keep(:) = false;
    for j = 1:n
        k = order(j);
        if ~available(k), continue; end
        keep(k) = true;
        available(k) = false;
        ids = find(available);
        % One vectorized neighbor check per retained AP; no N-by-N matrix.
        delta = bsxfun(@minus,xy(ids,:),xy(k,:));
        tooNear = hypot(delta(:,1),delta(:,2))<minDistance;
        available(ids(tooNear)) = false;
    end
end
info.candidateCount = n;
info.candidateEdgeCounts = counts;
info.retainedCandidateIndex = find(keep);
xy = xy(keep,:); edge = edge(keep);
info.retainedEdgeCounts = zeros(numel(edges.length),1);
if ~isempty(edge)
    info.retainedEdgeCounts = accumarray(edge,ones(numel(edge),1), ...
        [numel(edges.length),1],@sum,0);
end
info.minDistance = minDistance;
if minDistance>0
    info.process = 'random_sequential_hard_core';
else
    info.process = 'edge_ppp';
end
end
