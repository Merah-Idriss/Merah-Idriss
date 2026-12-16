function [UE_locs_all, VoronoiInner, BS_locs, BS_all, ...
        VoronoiExpanded, idx_inner, AreaUnion] = bsapPPPNetworkGen( ...
        lambda_BS, lambda_UE, area_side, N_real, h_UT, h_BS, ISD, varargin)
%NETWORKGEN Genuine PPP geometry with the original ICC seven-output API.
%   S is the centred square of side area_side; the padded square S_p has
%   side GuardFactor*area_side. All padded BSs define the tessellation.
%   Inner BSs are those located in S. Their cells are clipped to S without
%   re-tessellation, so outer BSs can own part of S near its boundary.
%
%   Intensities are planar densities [1/m^2]. BS and UE heights are fixed
%   at h_BS and h_UT; height never multiplies a Poisson mean. ISD is retained
%   for call compatibility and does not constrain a homogeneous PPP.
%
%   Name-value options:
%     GuardFactor             2     Padded-to-inner side-length ratio >= 1.
%     RngSeed                 []    Optional nonnegative integer RNG seed;
%                                    seeded calls restore the caller RNG.
%     Verbose                 false Print geometry counts and union area.
%     SampleUEOnPadded        false Sample UE PPP on S_p instead of S.
%     ReturnOnlyUEInsideUnion true  Retain only UEs inside S whose nearest
%                                    padded BS is an inner BS.
%     MinISDFactor,EdgeGapFactor 0   Legacy options: only zero is accepted.
%
%   BS_locs and BS_all are 3-by-N [x;y;height]. idx_inner is a logical
%   column in BS_all order. UE_locs_all is 3-by-maxCount-by-N_real, with
%   NaN padding. N_real=0 skips UE sampling and returns zeros(3,0,0).
%
%   Both Voronoi structs contain:
%     V         Concatenated finite polygon vertices, Nvertex-by-2.
%     C         Ncell-by-1 cell array indexing V (empty for an empty cell).
%     XY        Generator positions, Ncell-by-2, in original input order.
%     Polygons  Ncell-by-1 cell array of unclosed CCW vertex arrays.
%     Area      Ncell-by-1 areas [m^2].
%     Bounds    [xmin xmax ymin ymax] for their clipping rectangle.
%   VoronoiExpanded contains all padded BS cells clipped to S_p.
%   VoronoiInner contains inner BS cells clipped to S and additionally
%   GlobalIndices (indices in BS_all) and UnionArea=AreaUnion=sum(Area).
%   No polyshape Union object or toolbox functionality is required.
%
%   A zero padded-BS count raises an error instead of conditioning the
%   PPP by resampling. A positive padded count with no inner BSs returns
%   empty inner geometry and an empty retained UE population.

    narginchk(7, inf);
    validateattributes(lambda_BS, {'numeric'}, ...
        {'real','finite','scalar','nonnegative'}, mfilename, 'lambda_BS', 1);
    validateattributes(lambda_UE, {'numeric'}, ...
        {'real','finite','scalar','nonnegative'}, mfilename, 'lambda_UE', 2);
    validateattributes(area_side, {'numeric'}, ...
        {'real','finite','scalar','positive'}, mfilename, 'area_side', 3);
    validateattributes(N_real, {'numeric'}, ...
        {'real','finite','scalar','integer','nonnegative'}, mfilename, 'N_real', 4);
    validateattributes(h_UT, {'numeric'}, ...
        {'real','finite','scalar','nonnegative'}, mfilename, 'h_UT', 5);
    validateattributes(h_BS, {'numeric'}, ...
        {'real','finite','scalar','nonnegative'}, mfilename, 'h_BS', 6);
    validateattributes(ISD, {'numeric'}, ...
        {'real','finite','scalar','nonnegative'}, mfilename, 'ISD', 7);

    validFlag = @(x) isscalar(x) && (islogical(x) || ...
        (isnumeric(x) && isreal(x) && isfinite(x) && any(x == [0 1])));
    nonnegativeScalar = @(x) isnumeric(x) && isreal(x) && isscalar(x) ...
        && isfinite(x) && x >= 0;
    parser = inputParser;
    parser.FunctionName = mfilename;
    addParameter(parser, 'GuardFactor', 2, ...
        @(x) nonnegativeScalar(x) && x >= 1);
    addParameter(parser, 'RngSeed', [], @(x) isempty(x) || ...
        (nonnegativeScalar(x) && x == floor(x) && x <= 2^32-1));
    addParameter(parser, 'Verbose', false, validFlag);
    addParameter(parser, 'SampleUEOnPadded', false, validFlag);
    addParameter(parser, 'ReturnOnlyUEInsideUnion', true, validFlag);
    addParameter(parser, 'MinISDFactor', 0, nonnegativeScalar);
    addParameter(parser, 'EdgeGapFactor', 0, nonnegativeScalar);
    parse(parser, varargin{:});
    options = parser.Results;
    if options.MinISDFactor ~= 0 || options.EdgeGapFactor ~= 0
        error('BSAP:networkGen:NonPoissonOption', ...
            ['A homogeneous PPP requires MinISDFactor=0 and EdgeGapFactor=0. ' ...
             'Hard-core spacing and inset placement are not supported.']);
    end
    if ~isempty(options.RngSeed)
        previousRng = rng;
        restoreRng = onCleanup(@() rng(previousRng)); %#ok<NASGU>
        rng(double(options.RngSeed), 'twister');
    end

    L = double(area_side);
    paddedSide = double(options.GuardFactor) * L;
    innerBounds = [-L/2 L/2 -L/2 L/2];
    paddedBounds = [-paddedSide/2 paddedSide/2 -paddedSide/2 paddedSide/2];
    meanBS = double(lambda_BS) * paddedSide^2;
    if ~isfinite(meanBS) || ~isfinite(paddedSide)
        error('BSAP:networkGen:InvalidScale', ...
            'The padded side and Poisson mean must be finite.');
    end
    nAll = bsapPoisson(meanBS);
    if nAll == 0
        error('BSAP:networkGen:NoPaddedBS', ...
            ['The padded-window PPP realization contains no BS. ' ...
             'This realization is not replaced by a conditioned redraw.']);
    end
    XYall = paddedSide * (rand(nAll,2) - 0.5);
    idx_inner = XYall(:,1) >= innerBounds(1) ...
              & XYall(:,1) <= innerBounds(2) ...
              & XYall(:,2) >= innerBounds(3) ...
              & XYall(:,2) <= innerBounds(4);
    innerIndices = find(idx_inner);
    XYinner = XYall(idx_inner,:);

    [fullPolygons, fullAreas] = bsapVoronoiCells(XYall, paddedBounds);
    if isempty(innerIndices)
        clipPolygons = cell(0,1);
        clipAreas = zeros(0,1);
    else
        [clipPolygons, clipAreas] = ...
            bsapVoronoiCells(XYall, innerBounds, innerIndices);
    end
    VoronoiExpanded = packVoronoi(XYall, fullPolygons, fullAreas, paddedBounds);
    VoronoiInner = packVoronoi(XYinner, clipPolygons, clipAreas, innerBounds);
    AreaUnion = sum(clipAreas);
    VoronoiInner.UnionArea = AreaUnion;
    VoronoiInner.GlobalIndices = innerIndices;
    BS_all = [XYall.'; double(h_BS)*ones(1,nAll)];
    BS_locs = [XYinner.'; double(h_BS)*ones(1,size(XYinner,1))];

    UE_locs_all = zeros(3,0,N_real);
    if N_real > 0 && (~options.ReturnOnlyUEInsideUnion || ~isempty(innerIndices))
        sampleSide = L;
        if options.SampleUEOnPadded
            sampleSide = paddedSide;
        end
        meanUE = double(lambda_UE) * sampleSide^2;
        if ~isfinite(meanUE)
            error('BSAP:networkGen:InvalidUEMean', ...
                'The UE Poisson mean must be finite.');
        end
        populations = cell(1,N_real);
        maxCount = 0;
        for realization = 1:N_real
            nUE = bsapPoisson(meanUE);
            xy = sampleSide * (rand(nUE,2) - 0.5);
            if options.ReturnOnlyUEInsideUnion && nUE > 0
                inSquare = xy(:,1) >= innerBounds(1) ...
                         & xy(:,1) <= innerBounds(2) ...
                         & xy(:,2) >= innerBounds(3) ...
                         & xy(:,2) <= innerBounds(4);
                xy = xy(inSquare,:);
                if ~isempty(xy)
                    owner = bsapNearestOwner(XYall, xy);
                    xy = xy(idx_inner(owner),:);
                end
            end
            nKept = size(xy,1);
            populations{realization} = [xy.'; double(h_UT)*ones(1,nKept)];
            maxCount = max(maxCount,nKept);
        end
        UE_locs_all = NaN(3,maxCount,N_real);
        for realization = 1:N_real
            nKept = size(populations{realization},2);
            UE_locs_all(:,1:nKept,realization) = populations{realization};
        end
    end
    if options.Verbose
        fprintf(['networkGen: inner side %.3f m, padded side %.3f m, ' ...
            '%d padded BSs, %d inner BSs, union area %.6g m^2.\n'], ...
            L,paddedSide,nAll,numel(innerIndices),AreaUnion);
    end
end

function result = packVoronoi(XY, polygons, areas, bounds)
    nCells = numel(polygons);
    nVertices = sum(cellfun(@(p)size(p,1),polygons));
    V = zeros(nVertices,2);
    C = cell(nCells,1);
    offset = 0;
    for i = 1:nCells
        count = size(polygons{i},1);
        ids = offset + (1:count);
        V(ids,:) = polygons{i};
        C{i} = ids;
        offset = offset + count;
    end
    result = struct('V',V,'C',{C},'XY',XY, ...
        'Polygons',{polygons},'Area',areas(:),'Bounds',bounds);
end
