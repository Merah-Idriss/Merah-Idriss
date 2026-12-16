function net = buildDeployment(p, deployment)
%BUILDDEPLOYMENT Original ICC2026 BS geometry plus spaced genuine-edge APs.
% The inner square has side p.L and the padded square side GuardFactor*L.
% Padded BSs determine every cell. Only inner BSs are explicit transmitters;
% their full padded cells and clipped inner cells retain their original ids.
if nargin < 2, deployment = 1; end
validateattributes(p.L, {'numeric'}, {'real','finite','scalar','positive'});
validateattributes(p.GuardFactor, {'numeric'}, {'real','finite','scalar','>=',1});
validateattributes(p.covGridSpacing, {'numeric'}, {'real','finite','scalar','positive'});
validateattributes(p.ap.rAdmission, {'numeric'}, {'real','finite','scalar','nonnegative'});
validateattributes(p.observationSide, {'numeric'}, {'real','finite','scalar','positive','<=',p.L});
requireFullObservation = false;
if isfield(p,'requireFullObservation')
    flag = p.requireFullObservation;
    if ~(isscalar(flag) && (islogical(flag) || isnumeric(flag)) && isreal(flag) ...
            && isfinite(flag) && (flag == 0 || flag == 1))
        error('BSAP:ObservationFlag','requireFullObservation must be logical or zero/one.');
    end
    requireFullObservation = logical(flag);
end
previous = rng;
restore = onCleanup(@() rng(previous)); %#ok<NASGU>
layoutSeed = bsapSeed(p.seed, deployment, 0, 'geometry');
backend='icc2026'; minISDFactor=.6; edgeGapFactor=.7;
if isfield(p,'geometry')
    if isfield(p.geometry,'backend'), backend=p.geometry.backend; end
    if isfield(p.geometry,'minISDFactor'), minISDFactor=p.geometry.minISDFactor; end
    if isfield(p.geometry,'edgeGapFactor'), edgeGapFactor=p.geometry.edgeGapFactor; end
end
[~, Vin, BS, Ball, Vexp, innerMask, unionArea] = bsapNetworkGen( ...
    p.lambda_BS, p.lambda_UE, p.L, 0, p.h_UT, p.h_BS, p.ISD, ...
    'GuardFactor',p.GuardFactor,'RngSeed',layoutSeed,'Verbose',false, ...
    'Backend',backend,'MinISDFactor',minISDFactor,'EdgeGapFactor',edgeGapFactor);
if isempty(BS)
    error('BSAP:NoInnerBS', ...
        'Deployment %d contains no inner BS; the realization is not silently redrawn.', deployment);
end
net.id = deployment;
net.seed = layoutSeed;
net.geometryBackendRequested = char(backend);
net.geometryBackendUsed = Vin.BackendUsed;
net.geometryDescription = Vin.PlacementDescription;
net.innerSide = p.L;
net.paddedSide = p.GuardFactor*p.L;
net.innerBounds = [-p.L/2 p.L/2 -p.L/2 p.L/2];
net.paddedBounds = [-net.paddedSide/2 net.paddedSide/2 -net.paddedSide/2 net.paddedSide/2];
net.bsAllXY = Ball(1:2,:).';
net.bsXY = BS(1:2,:).';
net.bsGlobal = find(innerMask);
net.globalToBS = zeros(size(Ball,2),1);
net.globalToBS(net.bsGlobal) = (1:size(BS,2)).';
net.nBS = size(BS,2);
net.cellsFull = Vexp.Polygons(net.bsGlobal);
net.cellsClip = Vin.Polygons;
net.areaFull = Vexp.Area(net.bsGlobal);
net.areaClip = Vin.Area;
if any(net.areaClip <= 0) || any(~isfinite(net.areaClip))
    error('BSAP:DegenerateInnerCell', 'An explicit BS has no positive clipped cell area.');
end
net.correction = net.areaFull ./ net.areaClip;
net.areaUnion = unionArea;
net.AreaUnion = unionArea;
net.VorIn = Vin;
net.VorExp = Vexp;
net.BS_locs = BS;
net.BS_all = Ball;
net.idx_inner = innerMask;

% The original effective inner union need not fill the requested observation
% square. Record its exact intersection; never silently identify the two.
net.observationSide = p.observationSide;
net.observationBounds = [-p.observationSide/2 p.observationSide/2 ...
    -p.observationSide/2 p.observationSide/2];
observationAreas = areasInBox(net.cellsClip,net.observationBounds);
net.observationArea = p.observationSide^2;
net.observationCoverageArea = sum(observationAreas);
net.observationCoverageFraction = min(1,max(0, ...
    net.observationCoverageArea/net.observationArea));
net.observationDomain = 'observation square intersect explicit-owner inner union';
coverageTolerance = 1e-8*max(1,net.observationArea);
if net.observationArea-net.observationCoverageArea > coverageTolerance
    message = sprintf(['Only %.4f%% of the observation square is covered by explicit-owner cells. ' ...
        'CDFs use the observation square intersected with the effective inner union.'], ...
        100*net.observationCoverageFraction);
    if requireFullObservation
        error('BSAP:ObservationCoverage','%s',message);
    else
        warning('BSAP:ObservationCoverage','%s',message);
    end
end
net.observationInset = (p.L-p.observationSide)/2;
% AP support now includes inner-padded BS interfaces. Its only truncation
% is the original inner square, so candidate completeness is a square-margin
% diagnostic rather than a requirement that the halo have explicit BS owners.
net.apSupportBounds = net.innerBounds;
net.apEdgeScope = 'all_edges_incident_to_explicit_BS';
net.observationAPComplete = net.observationInset >= p.ap.rAdmission;
haloHalf = p.observationSide/2+p.ap.rAdmission;
haloAreas = areasInBox(net.cellsClip,[-haloHalf haloHalf -haloHalf haloHalf]);
haloArea = (2*haloHalf)^2;
net.observationHaloCoverageArea = sum(haloAreas); % Explicit traffic-owner coverage
net.observationHaloCoverageFraction = min(1,max(0,sum(haloAreas)/haloArea));
if ~net.observationAPComplete
    warning('BSAP:ObservationAPMargin', ...
        ['Observation inset %.4g m is below AP admission radius %.4g m. ' ...
         'Genuine inner-padded edges are included, but AP positions outside the ' ...
         'inner square are not simulated.'],net.observationInset,p.ap.rAdmission);
end

% ALL genuine edges incident to explicit BSs, including inner-padded pairs.
% Global owner ids retain the actual neighbor even when its local id is 0.
net.edges = bsapSharedEdges(net.bsAllXY, net.bsGlobal, p.L);
if isempty(net.edges.length)
    net.meanEdgeLength = 0;
else
    net.meanEdgeLength = mean(net.edges.length);
end
net.referenceMeanEdgeLength = net.meanEdgeLength;
hasReference = false;
if isfield(p.ap,'referenceMeanEdgeLength') && ~isempty(p.ap.referenceMeanEdgeLength)
    reference = p.ap.referenceMeanEdgeLength;
    if ~isnumeric(reference) || ~isreal(reference) || ~isscalar(reference) ...
            || ~(isnan(reference) || (isfinite(reference) && reference > 0))
        error('BSAP:APReferenceLength', ...
            'ap.referenceMeanEdgeLength must be a positive scalar, NaN, or empty.');
    end
    if isfinite(reference)
        net.referenceMeanEdgeLength = double(reference);
        hasReference = true;
    end
end
if isfield(p.ap,'lambda') && ~isempty(p.ap.lambda)
    validateattributes(p.ap.lambda, {'numeric'}, {'real','finite','scalar','nonnegative'});
    net.lambdaAP = p.ap.lambda;
    net.apCalibrationMode = 'fixed_intensity';
else
    validateattributes(p.ap.meanPerEdge, {'numeric'}, {'real','finite','scalar','nonnegative'});
    if net.referenceMeanEdgeLength > 0
        net.lambdaAP = p.ap.meanPerEdge/net.referenceMeanEdgeLength;
    else
        net.lambdaAP = 0;
    end
    if hasReference
        net.apCalibrationMode = 'reference_edge_length';
    else
        % This is a pilot calibration only. Production drivers must reuse
        % its resulting lambdaAP (or reference length) for every BS layout.
        net.apCalibrationMode = 'pilot_edge_length';
    end
end
% lambdaAP/meanAPPerEdge describe candidates BEFORE spacing, not the
% retained hard-core intensity. Report the actual retained count separately.
net.meanAPPerEdge = net.lambdaAP*net.meanEdgeLength;
net.apMinDistance = bsapAPMinDistance(p.ap);
[net.apXY,net.apEdge,sampling] = bsapSampleEdgeAPs(net.edges,net.lambdaAP, ...
    net.apMinDistance,bsapSeed(p.seed,deployment,0,'ap-ppp'), ...
    bsapSeed(p.seed,deployment,0,'ap-spacing'));
net.apPointProcess = sampling.process;
net.nCandidateAP = sampling.candidateCount;
net.apCandidateEdgeCounts = sampling.candidateEdgeCounts;
net.apEdgeCounts = sampling.retainedEdgeCounts;
net.apRetainedCandidateIndex = sampling.retainedCandidateIndex;
net.realizedAPPerEdge = size(net.apXY,1)/max(1,numel(net.edges.length));
net.apAdjacentBS = net.edges.bs(net.apEdge,:);
net.apAdjacentGlobalBS = net.edges.bsGlobal(net.apEdge,:);
net.nAP = size(net.apXY,1);
net.nTx = net.nBS + net.nAP;
net.txXY = [net.bsXY;net.apXY];
net.txHeight = [repmat(p.h_BS,net.nBS,1);repmat(p.h_AP,net.nAP,1)];
net.txPower = [repmat(p.bs.powerW,net.nBS,1);repmat(p.ap.powerW,net.nAP,1)];
net.txMH = [repmat(p.bs.MH,net.nBS,1);repmat(p.ap.MH,net.nAP,1)];
net.txMV = [repmat(p.bs.MV,net.nBS,1);repmat(p.ap.MV,net.nAP,1)];
net.txM = net.txMH .* net.txMV;
net.isBS = [true(net.nBS,1);false(net.nAP,1)];

% Exact clipped tile areas preserve the original inner-owner union and do
% not introduce another simulation region. Grid centroids remain in their
% owning cells even for small boundary intersections.
net.grid = covarianceGrid(net.cellsClip,p.L,p.covGridSpacing);
[net.grid.ap,net.grid.admitted] = bsapAssignAP(net,net.grid.xy,net.grid.bs,p, ...
    bsapSeed(p.seed,deployment,0,'grid-assignment'));
end

function grid = covarianceGrid(polygons,L,requestedSpacing)
nSide = max(1,ceil(L/requestedSpacing));
h = L/nSide;
grid.xy = zeros(0,2);
grid.area = zeros(0,1);
grid.bs = zeros(0,1);
grid.spacing = h;
for b = 1:numel(polygons)
    polygon = polygons{b};
    if isempty(polygon), continue; end
    firstX = max(1,floor((min(polygon(:,1))+L/2)/h)+1);
    lastX = min(nSide,ceil((max(polygon(:,1))+L/2)/h));
    firstY = max(1,floor((min(polygon(:,2))+L/2)/h)+1);
    lastY = min(nSide,ceil((max(polygon(:,2))+L/2)/h));
    for ix = firstX:lastX
        x0 = -L/2+(ix-1)*h; x1 = x0+h;
        for iy = firstY:lastY
            y0 = -L/2+(iy-1)*h; y1 = y0+h;
            piece = clipHalfplane(polygon,[1 0],x1);
            piece = clipHalfplane(piece,[-1 0],-x0);
            piece = clipHalfplane(piece,[0 1],y1);
            piece = clipHalfplane(piece,[0 -1],-y0);
            [area,centroid] = polygonMoments(piece);
            if area <= 1e-14*max(1,h^2), continue; end
            grid.xy(end+1,:) = centroid; %#ok<AGROW>
            grid.area(end+1,1) = area; %#ok<AGROW>
            grid.bs(end+1,1) = b; %#ok<AGROW>
        end
    end
end
grid.n = size(grid.xy,1);
end

function result = clipHalfplane(polygon,normal,bound)
result = zeros(0,2);
if isempty(polygon), return; end
previous = polygon(end,:);
oldValue = previous*normal.'-bound;
oldInside = oldValue <= 0;
for k = 1:size(polygon,1)
    current = polygon(k,:);
    value = current*normal.'-bound;
    inside = value <= 0;
    if inside ~= oldInside
        fraction = oldValue/(oldValue-value);
        result(end+1,:) = previous+fraction*(current-previous); %#ok<AGROW>
    end
    if inside, result(end+1,:) = current; end %#ok<AGROW>
    previous = current; oldValue = value; oldInside = inside;
end
end

function [area,centroid] = polygonMoments(polygon)
area = 0; centroid = [NaN NaN];
if size(polygon,1) < 3, return; end
origin = polygon(1,:);
local = bsxfun(@minus,polygon,origin);
next = local([2:end,1],:);
cross = local(:,1).*next(:,2)-next(:,1).*local(:,2);
twiceSignedArea = sum(cross);
if twiceSignedArea == 0, return; end
area = abs(twiceSignedArea)/2;
centroid = origin+sum(bsxfun(@times,local+next,cross),1)/(3*twiceSignedArea);
end

function areas=areasInBox(polygons,bounds)
% Diagnostics clip ORIGINAL returned polygons; never retessellate sites.
areas=zeros(numel(polygons),1);
for k=1:numel(polygons)
    piece=clipHalfplane(polygons{k},[1 0],bounds(2));
    piece=clipHalfplane(piece,[-1 0],-bounds(1));
    piece=clipHalfplane(piece,[0 1],bounds(4));
    piece=clipHalfplane(piece,[0 -1],-bounds(3));
    areas(k)=polygonMoments(piece);
end
end
