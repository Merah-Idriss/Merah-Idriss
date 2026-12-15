function [polygons, areas] = bsapVoronoiCells(XY, boxBounds, generatorIndices)
%BSAPVORONOICELLS Bounded planar Voronoi cells without toolbox functions.
%   P = bsapVoronoiCells(XY,[xmin xmax ymin ymax]) returns one cell per
%   row of XY. P{i} is an Nvertex-by-2 counterclockwise convex polygon,
%   without a repeated closing vertex. Empty or zero-area cells are 0-by-2.
%   [P,A] also returns the polygon areas as a column vector in square metres.
%
%   P = bsapVoronoiCells(XY,boxBounds,ids) returns cells only for the listed
%   generators, in ids order. ALL rows of XY still define the tessellation.
%   This clips selected cells without re-tessellating the selected sites.
%
%   Each rectangle is clipped by perpendicular-bisector halfplanes. Thus
%   no Mapping, Statistics, or other toolbox is required. Identical sites
%   are resolved deterministically in favour of their first input row.

    narginchk(2, 3);
    validateattributes(XY, {'numeric'}, {'real','finite','2d'}, ...
        mfilename, 'XY', 1);
    if size(XY,2) ~= 2
        error('BSAP:Voronoi:InvalidSites', 'XY must have exactly two columns.');
    end
    validateattributes(boxBounds, {'numeric'}, ...
        {'real','finite','vector','numel',4}, mfilename, 'boxBounds', 2);
    XY = double(XY);
    boxBounds = double(boxBounds(:).');
    if boxBounds(1) >= boxBounds(2) || boxBounds(3) >= boxBounds(4)
        error('BSAP:Voronoi:InvalidBounds', ...
            'Bounds must satisfy xmin < xmax and ymin < ymax.');
    end
    nSites = size(XY, 1);
    if nargin < 3
        generatorIndices = (1:nSites).';
    else
        validateattributes(generatorIndices, {'numeric'}, ...
            {'real','finite','integer','positive'}, ...
            mfilename, 'generatorIndices', 3);
        if ~isempty(generatorIndices) && ~isvector(generatorIndices)
            error('BSAP:Voronoi:InvalidGeneratorIndex', ...
                'Generator indices must be an index vector.');
        end
        generatorIndices = double(generatorIndices(:));
        if any(generatorIndices > nSites)
            error('BSAP:Voronoi:InvalidGeneratorIndex', ...
                'Generator indices must refer to rows of XY.');
        end
    end

    nOutput = numel(generatorIndices);
    polygons = cell(nOutput, 1);
    areas = zeros(nOutput, 1);
    rectangle = [boxBounds(1), boxBounds(3); ...
                 boxBounds(2), boxBounds(3); ...
                 boxBounds(2), boxBounds(4); ...
                 boxBounds(1), boxBounds(4)];
    coordScale = max([1; abs(XY(:)); abs(boxBounds(:))]);
    tol = 64 * eps(coordScale);

    for iOutput = 1:nOutput
        i = generatorIndices(iOutput);
        p = XY(i, :);
        polygon = rectangle;
        for j = 1:nSites
            if j == i
                continue;
            end
            delta = XY(j, :) - p;
            distance = hypot(delta(1), delta(2));
            if distance == 0
                if j < i
                    polygon = zeros(0, 2);
                    break;
                end
                continue;
            end
            normal = delta / distance;
            midpoint = p + delta / 2;
            signedDistance = (polygon(:,1) - midpoint(1)) * normal(1) ...
                           + (polygon(:,2) - midpoint(2)) * normal(2);
            if all(signedDistance <= tol)
                continue;
            end
            if all(signedDistance > tol)
                polygon = zeros(0, 2);
                break;
            end
            polygon = clipHalfplane(polygon, signedDistance, tol);
            if size(polygon, 1) < 3
                polygon = zeros(0, 2);
                break;
            end
        end
        polygon = removeRepeatedVertices(polygon, tol);
        if size(polygon, 1) >= 3
            % Translate first to avoid cancellation in the shoelace sum.
            shifted = bsxfun(@minus, polygon, polygon(1,:));
            next = [2:size(shifted,1), 1];
            signedArea = 0.5 * sum(shifted(:,1).*shifted(next,2) ...
                                - shifted(:,2).*shifted(next,1));
            if signedArea < 0
                polygon = flipud(polygon);
                signedArea = -signedArea;
            end
            if signedArea > 0
                areas(iOutput) = signedArea;
            else
                polygon = zeros(0, 2);
            end
        else
            polygon = zeros(0, 2);
        end
        polygons{iOutput} = polygon;
    end
end

function result = clipHalfplane(polygon, signedDistance, tol)
% Keep the halfplane whose signed distances are nonpositive.
    nVertices = size(polygon, 1);
    result = zeros(nVertices + 1, 2);
    nResult = 0;
    previous = nVertices;
    previousInside = signedDistance(previous) <= tol;
    for current = 1:nVertices
        currentInside = signedDistance(current) <= tol;
        if currentInside ~= previousInside
            denominator = signedDistance(previous) - signedDistance(current);
            fraction = signedDistance(previous) / denominator;
            fraction = min(1, max(0, fraction));
            nResult = nResult + 1;
            result(nResult,:) = polygon(previous,:) ...
                + fraction * (polygon(current,:) - polygon(previous,:));
        end
        if currentInside
            nResult = nResult + 1;
            result(nResult,:) = polygon(current,:);
        end
        previous = current;
        previousInside = currentInside;
    end
    result = result(1:nResult,:);
end

function polygon = removeRepeatedVertices(polygon, tol)
    if isempty(polygon)
        polygon = zeros(0, 2);
        return;
    end
    keep = [true; hypot(diff(polygon(:,1)),diff(polygon(:,2))) > tol];
    polygon = polygon(keep,:);
    if size(polygon,1) > 1 && ...
            hypot(polygon(end,1)-polygon(1,1), ...
                  polygon(end,2)-polygon(1,2)) <= tol
        polygon(end,:) = [];
    end
end
