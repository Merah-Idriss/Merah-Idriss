function [UE_locs_all, VoronoiInner, BS_locs, BS_all, VoronoiExpanded, idx_inner, AreaUnion] = networkGen( ...
        lambda_BS, lambda_UE, area_side, N_real, h_UT, h_BS, ISD, varargin)
% NETWORKGEN
% - Generate BSs on padded window S_padded (side s*L), hardcore + edge gap
% - Voronoi tessellate on S_padded (once), clipped to S_padded
% - Keep INNER generators (those inside S), and CLIP their cells to S
% - Build UNION U of those clipped inner cells (consideration zone)
% - Sample UEs on chosen domain (inner or padded); RETURN ONLY UEs inside U
%
% Inputs:
%   lambda_BS, lambda_UE : intensities (per m^2)
%   area_side  : L (inner window side, meters) -> S = [-L/2, L/2]^2
%   N_real     : number of UE realizations
%   h_UT       : UE height upper bound (z ~ U[0,h_UT])
%   h_BS       : BS height
%   ISD        : inter-site distance (used to set d_min_bs = 0.6*ISD)
%
% Name-Value options:
%   'GuardFactor'               (default 2)   -> padded side = s*L
%   'Verbose'                   (default false)
%   'RngSeed'                   (default [])
%   'SampleUEOnPadded'          (default true)  % sample on S_padded (true) or S (false)
%   'ReturnOnlyUEInsideUnion'   (default true)  % keep only UEs in union U
%   'MinISDFactor'              (default 0.6)   % d_min_bs = factor*ISD
%   'EdgeGapFactor'             (default 0.7)   % edge gap = factor*d_min_bs
%
% Outputs:
%   UE_locs_all      3 x max(n_in_r) x N_real   UEs kept (inside union U), NaN-padded
%   VoronoiInner     struct with fields:
%                    .V (Nv x 2), .C (cell), .XY (N_in x 2),
%                    .Union (polyshape U), .UnionArea (scalar)
%                    (cells are the padded tessellation cells for inner generators,
%                     clipped to S; no re-tessellation)
%   BS_locs          3xN_in   Inner BS 3D positions [x;y;z] (generators in S)
%   BS_all           3xN_all  All BS 3D positions on S_padded
%   VoronoiExpanded  struct with fields: .V, .C, .XY  (tessellation on S_padded)
%   idx_inner        logical(N_all,1)  true for generators in S
%   AreaUnion        scalar, total area of consideration zone = area(Union of inner cells)
%
% Notes:
% - You can ignore AreaUnion by not capturing the 7th output.

    % ---------- Parse options ----------
    p = inputParser;
    addParameter(p, 'GuardFactor', 2, @(x)isnumeric(x)&&isscalar(x)&&x>=1);
    addParameter(p, 'Verbose', false, @(x)islogical(x)&&isscalar(x));
    addParameter(p, 'RngSeed', [], @(x) isempty(x) || (isnumeric(x)&&isscalar(x)));
    addParameter(p, 'SampleUEOnPadded', true, @(x)islogical(x)&&isscalar(x));
    addParameter(p, 'ReturnOnlyUEInsideUnion', true, @(x)islogical(x)&&isscalar(x));
    addParameter(p, 'MinISDFactor', 0.6, @(x)isnumeric(x)&&isscalar(x)&&x>=0);
    addParameter(p, 'EdgeGapFactor', 0.7, @(x)isnumeric(x)&&isscalar(x)&&x>=0);
    parse(p, varargin{:});
    s        = p.Results.GuardFactor;
    verbose  = p.Results.Verbose;
    rngseed  = p.Results.RngSeed;
    sampleOnPadded = p.Results.SampleUEOnPadded;
    returnOnlyInU  = p.Results.ReturnOnlyUEInsideUnion;
    minISDFac = p.Results.MinISDFactor;
    edgeGapFac= p.Results.EdgeGapFactor;

    if ~isempty(rngseed), rng(rngseed); end

    % ---------- Geometry: inner window S ----------
    L  = area_side;
    xmin = -L/2;  xmax =  L/2;
    ymin = -L/2;  ymax =  L/2;

    % Padded window S_padded
    Lx = s * L;
    xminX = -Lx/2;  xmaxX =  Lx/2;
    yminX = -Lx/2;  ymaxX =  Lx/2;

    innerBox = polyshape([xmin xmin xmax xmax], [ymin ymax ymax ymin]);
    % paddedBox = polyshape([xminX xminX xmaxX xmaxX], [yminX ymaxX ymaxX yminX]);  % (unused)

    % ---------- Hardcore + edge margin on S_padded ----------
    d_min_bs   = minISDFac * ISD;
    d_edge_min = edgeGapFac  * d_min_bs;

    xe_min = xminX + d_edge_min;  xe_max = xmaxX - d_edge_min;
    ye_min = yminX + d_edge_min;  ye_max = ymaxX - d_edge_min;
    if xe_min >= xe_max || ye_min >= ye_max
        error('Edge margin %.2f too large for padded side %.2f (s=%.2f).', d_edge_min, Lx, s);
    end

    % ---------- BS count on padded window ----------
    N_BS_target_ext = poissrnd(lambda_BS * (Lx^2));

    % ---------- Place BSs on padded inset (greedy Poisson-disk) ----------
    XY_all = zeros(0,2);
    max_tries_place = max(1000, 30*max(1,N_BS_target_ext));
    tries = 0;
    while (size(XY_all,1) < N_BS_target_ext) && (tries < max_tries_place)
        tries = tries + 1;
        x = xe_min + (xe_max - xe_min) * rand;
        y = ye_min + (ye_max - ye_min) * rand;
        if isempty(XY_all)
            ok = true;
        else
            dx = XY_all(:,1) - x;
            dy = XY_all(:,2) - y;
            ok = all(dx.^2 + dy.^2 >= d_min_bs^2);
        end
        if ok
            XY_all(end+1,:) = [x, y]; %#ok<AGROW>
        end
    end
    if isempty(XY_all)
        error('MUMIMO:EmptyWindow','No sites drawn in the padded window.');
    end
    if size(XY_all,1) < N_BS_target_ext && verbose
        warning('Placed %d/%d BSs on padded inset.', size(XY_all,1), N_BS_target_ext);
    end

    % ---------- Voronoi on S_padded (ALL BS), clipped to S_padded ----------
    % Clip perpendicular bisectors to the observation box in generator order.
    XYx = XY_all;
    polygons = bsapVoronoiCells(XYx,[xminX xmaxX yminX ymaxX]);
    Vx = vertcat(polygons{:});
    Cx = cell(size(polygons));
    offset = 0;
    for site = 1:numel(polygons)
        n = size(polygons{site},1);
        Cx{site} = offset + (1:n);
        offset = offset + n;
    end

    % ---------- Inner vs outer generators (based on position in S) ----------
    inMask     = (XYx(:,1) >= xmin) & (XYx(:,1) <= xmax) & (XYx(:,2) >= ymin) & (XYx(:,2) <= ymax);
    idx_inner  = inMask;

    % ---------- CLIP inner-generator cells to S (no re-tessellation) ----------
    V_in = []; C_in = {}; XY_in = XYx(idx_inner,:); vcount = 0;
    inner_ids = find(idx_inner);

    for ii = 1:numel(inner_ids)
        j = inner_ids(ii);
        ids = Cx{j};
        if isempty(ids) || numel(ids) < 3 || any(isnan(ids)), continue; end
        poly_xy = Vx(ids, :);
        try
            pj = polyshape(poly_xy(:,1), poly_xy(:,2));
            if pj.NumRegions == 0, continue; end
            pjS = intersect(pj, innerBox);       % clip to S
            if area(pjS) <= 0, continue; end

            % Extract a single boundary loop (convex ? rectangle -> single loop)
            [xv, yv] = boundary(pjS);
            mask = ~(isnan(xv) | isnan(yv));
            xv = xv(mask); yv = yv(mask);
            if isempty(xv), continue; end
            % remove repeated last=first point if present
            if numel(xv)>=2 && xv(1)==xv(end) && yv(1)==yv(end)
                xv(end) = []; yv(end) = [];
            end

            V_in = [V_in; [xv(:), yv(:)]]; %#ok<AGROW>
            C_in{end+1,1} = (vcount+1):(vcount+numel(xv)); %#ok<AGROW>
            vcount = vcount + numel(xv);
        catch
            % skip degenerate polygon
        end
    end

    if numel(C_in) ~= numel(inner_ids)
        error('MUMIMO:Geometry','Clipping lost a cell. Check the site coordinates.');
    end

    % ---------- Union U of inner cells (consideration zone) ----------
    U = polyshape();
    for k = 1:numel(C_in)
        ids = C_in{k};
        if isempty(ids), continue; end
        pk = polyshape(V_in(ids,1), V_in(ids,2));
        if pk.NumRegions == 0, continue; end
        U = union(U, pk);
    end
    U = simplify(U);
    AreaUnion = area(U);

    % ---------- Outputs (BS & Voronoi) ----------
    VoronoiExpanded.V  = Vx;
    VoronoiExpanded.C  = Cx;
    VoronoiExpanded.XY = XYx;

    VoronoiInner.V        = V_in;
    VoronoiInner.C        = C_in;
    VoronoiInner.XY       = XY_in;     % generators IN S
    VoronoiInner.Union    = U;         % consideration zone (polyshape)
    VoronoiInner.UnionArea= AreaUnion; % total area of consideration zone

    BS_all = [XYx.'; h_BS * ones(1, size(XYx,1))];

    XYZ     = [XY_in.'; h_BS * ones(1, size(XY_in,1))];
    BS_locs = XYZ;

    % ---------- UEs: sample on chosen domain; return only inside U ----------
    UE_locs_all = zeros(3,0,N_real); % default zero-size if no U inside
    if returnOnlyInU
        if sampleOnPadded
            % sample on S_padded
            xminS = xminX; xmaxS = xmaxX; yminS = yminX; ymaxS = ymaxX;
            A_domain = Lx^2;
        else
            % sample on S
            xminS = xmin;  xmaxS = xmax;  yminS = ymin;  ymaxS = ymax;
            A_domain = L^2;
        end

        % UE intensity is planar. Height is an independent mark.
        N_UE_domain = poissrnd(lambda_UE * A_domain, [1, N_real]);

        UE_in_cells = cell(1, N_real);
        max_n_in = 0;

        for r = 1:N_real
            n = N_UE_domain(r);
            if n == 0, UE_in_cells{r} = zeros(3,0); continue; end

            % Sample uniformly on the chosen domain
            x = xminS + (xmaxS - xminS) * rand(1, n);
            y = yminS + (ymaxS - yminS) * rand(1, n);
            z = h_UT * rand(1, n);

            % Keep only those inside the union U
            inside = isinterior(U, x, y);
            xi = x(inside); yi = y(inside); zi = z(inside);

            UE_in_cells{r} = [xi; yi; zi];
            if numel(xi) > max_n_in, max_n_in = numel(xi); end
        end

        % Pack with NaN padding
        UE_locs_all = NaN(3, max_n_in, N_real);
        for r = 1:N_real
            Ui = UE_in_cells{r};
            if isempty(Ui), continue; end
            UE_locs_all(:, 1:size(Ui,2), r) = Ui;
        end
    else
        % Legacy behavior: sample uniformly in S and return (no filtering)
        A = L^2;
        N_UE = poissrnd(lambda_UE * A, [1, N_real]);
        max_UE = max(N_UE);
        UE_locs_all = NaN(3, max_UE, N_real);
        for r = 1:N_real
            if N_UE(r) == 0, continue; end
            Ux = L * (rand(1, N_UE(r)) - 0.5);
            Uy = L * (rand(1, N_UE(r)) - 0.5);
            Uz = h_UT * rand(1, N_UE(r));
            UE_locs_all(:, 1:N_UE(r), r) = [Ux; Uy; Uz];
        end
    end

end
