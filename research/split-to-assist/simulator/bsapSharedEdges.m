function edges = bsapSharedEdges(allXY, innerIds, L)
%BSAPSHAREDEDGES Genuine Voronoi edges incident to at least one explicit BS.
% All padded BSs constrain the bisectors. The inner square only truncates
% their extent; it never supplies artificial rectangular supporting edges.
% bsGlobal stores the two true owners; bs uses 0 for a nonexplicit owner.
edges = struct('p1',zeros(0,2),'p2',zeros(0,2), ...
    'bs',zeros(0,2),'bsGlobal',zeros(0,2),'length',zeros(0,1));
innerIds = innerIds(:);
n = size(allXY,1);
local = zeros(n,1); local(innerIds) = (1:numel(innerIds)).';
tol = 1e-10*max(1,L);
boxNormals = [1 0;-1 0;0 1;0 -1];
for i = 1:numel(innerIds)
    first = innerIds(i);
    a = allXY(first,:);
    % Each inner-inner edge occurs once; inner-padded edges are included too.
    others = find(local==0 | local>i).';
    for second = others
        b = allXY(second,:);
        delta = b-a;
        separation = hypot(delta(1),delta(2));
        if separation <= tol, continue; end
        midpoint = (a+b)/2;
        direction = [-delta(2),delta(1)]/separation;
        normals = bsxfun(@minus,allXY,a);
        lengths = hypot(normals(:,1),normals(:,2));
        use = lengths>tol;
        normals = bsxfun(@rdivide,normals(use,:),lengths(use));
        coefficients = [normals;boxNormals]*direction.';
        bounds = [lengths(use)/2-normals*(midpoint-a).'; ...
            L/2-boxNormals*midpoint.'];
        parallel = abs(coefficients)<=1e-12;
        if any(bounds(parallel)<-tol), continue; end
        cuts = bounds(~parallel)./coefficients(~parallel);
        signs = coefficients(~parallel);
        low = max([-Inf;cuts(signs<0)]);
        high = min([Inf;cuts(signs>0)]);
        if ~isfinite(low) || ~isfinite(high) || high-low<=tol, continue; end
        edges.p1(end+1,:) = midpoint+low*direction; %#ok<AGROW>
        edges.p2(end+1,:) = midpoint+high*direction; %#ok<AGROW>
        edges.bs(end+1,:) = [i,local(second)]; %#ok<AGROW>
        edges.bsGlobal(end+1,:) = [first,second]; %#ok<AGROW>
        edges.length(end+1,1) = high-low; %#ok<AGROW>
    end
end
end
