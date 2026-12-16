function ue = generateUEs(net,p,realization)
%GENERATEUES Planar PPP in original inner square plus load-only quadrature.
% Actual population points keep the nearest padded BS only if it is an
% explicit inner BS. Extra points ensure minimum cell quadrature resolution;
% they never enter observation CDFs or count as a simulated UE population.
validateattributes(p.lambda_UE, {'numeric'}, {'real','finite','scalar','nonnegative'});
validateattributes(p.minPointsPerCell, {'numeric'}, {'real','finite','scalar','integer','nonnegative'});
validateattributes(p.observationSide, {'numeric'}, {'real','finite','scalar','positive','<=',p.L});
previous = rng;
restore = onCleanup(@() rng(previous)); %#ok<NASGU>
seed = bsapSeed(p.seed,net.id,realization,'ue-population');
rng(seed,'twister');
nPopulationSquare = bsapPoisson(p.lambda_UE*p.L^2);
xy = p.L*(rand(nPopulationSquare,2)-0.5);
if nPopulationSquare > 0
    globalOwner = bsapNearestOwner(net.bsAllXY,xy);
    bs = net.globalToBS(globalOwner);
    keep = bs > 0;
    xy = xy(keep,:); bs = bs(keep);
else
    bs = zeros(0,1);
end
isPopulation = true(size(xy,1),1);
nPopulation = size(xy,1);
bs = bs(:);
% Freeze physical associations before numerical quadrature is supplemented.
% Changing minPointsPerCell must not reassign an actual population UE.
[populationAP,populationAdmission] = bsapAssignAP(net,xy,bs,p, ...
    bsapSeed(p.seed,net.id,realization,'ue-assignment'));
counts = zeros(net.nBS,1);
if ~isempty(bs)
    counts = accumarray(bs,ones(numel(bs),1),[net.nBS,1],@sum,0);
end
for b = 1:net.nBS
    count = max(0,p.minPointsPerCell-counts(b));
    if count == 0, continue; end
    extra = sampleConvexPolygon(net.cellsClip{b},count);
    xy = [xy;extra]; %#ok<AGROW>
    bs = [bs;repmat(b,count,1)]; %#ok<AGROW>
    isPopulation = [isPopulation;false(count,1)]; %#ok<AGROW>
end
counts = zeros(net.nBS,1);
if ~isempty(bs)
    counts = accumarray(bs,ones(numel(bs),1),[net.nBS,1],@sum,0);
end
extraIds = (nPopulation+1:size(xy,1)).';
if isempty(extraIds)
    ap = populationAP;
    admitted = populationAdmission;
else
    assigned = populationAP(populationAP > 0);
    initialCounts = zeros(net.nAP,1);
    if ~isempty(assigned)
        initialCounts = accumarray(assigned(:),ones(numel(assigned),1),[net.nAP,1],@sum,0);
    end
    [extraAP,extraAdmission] = bsapAssignAP(net,xy(extraIds,:),bs(extraIds),p, ...
        bsapSeed(p.seed,net.id,realization,'ue-supplement-assignment'),initialCounts);
    ap = [populationAP;extraAP];
    admitted = [populationAdmission,extraAdmission];
end
ue.xy = xy;
ue.bs = bs;
ue.ap = ap;
ue.admitted = admitted;
ue.isPopulation = isPopulation;
ue.areaWeight = zeros(size(bs));
if ~isempty(bs)
    ue.areaWeight = net.areaFull(bs)./counts(bs);
end
ue.observe = isPopulation & abs(xy(:,1)) <= p.observationSide/2 ...
    & abs(xy(:,2)) <= p.observationSide/2;
ue.n = size(xy,1);
ue.nPopulation = sum(isPopulation);
ue.nPopulationSquare = nPopulationSquare;
ue.nObserved = sum(ue.observe);
ue.nByBS = counts;
ue.seed = seed;
ue.realization = realization;
ue.deployment = net.id;
end

function xy = sampleConvexPolygon(polygon,count)
% Area-weighted fan triangles give uniform samples without rejection.
if size(polygon,1) < 3
    error('BSAP:EmptyQuadratureCell','Cannot supplement an empty cell.');
end
origin = polygon(1,:);
first = bsxfun(@minus,polygon(2:end-1,:),origin);
second = bsxfun(@minus,polygon(3:end,:),origin);
area = abs(first(:,1).*second(:,2)-first(:,2).*second(:,1))/2;
if ~isfinite(sum(area)) || sum(area) <= 0
    error('BSAP:DegenerateQuadratureCell','Cannot sample a zero-area cell.');
end
cumulative = cumsum(area)/sum(area);
xy = zeros(count,2);
for k = 1:count
    triangle = find(rand <= cumulative,1,'first');
    if isempty(triangle), triangle = numel(area); end
    radial = sqrt(rand); fraction = rand;
    xy(k,:) = origin+radial*((1-fraction)*first(triangle,:)+fraction*second(triangle,:));
end
end
