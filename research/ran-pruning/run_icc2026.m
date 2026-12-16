function out = run_icc2026(draws, seed)
%RUN_ICC2026 Compare load-aware Bernoulli thinning and greedy site removal.
%   out = run_icc2026(250,34) returns the baseline and three selected layouts.
%   Each mask is evaluated at the same demand points with the same channel
%   draws. This is a reduced public experiment based on Algorithm 1.

    if nargin < 1, draws = 250; end
    if nargin < 2, seed = 34; end
    validateattributes(draws, {'double'}, {'scalar','integer','positive','finite'});
    validateattributes(seed, {'double'}, {'scalar','integer','>=',0,'<',2^32});
    previous = rng;
    restore = onCleanup(@() rng(previous)); %#ok<NASGU>
    rng(seed, 'twister');

    [s,c] = makeScenario();
    n = size(s.sites,1);
    base = ndi.solve(s,c,true(n,1),1);
    assert(base.stable && base.edge > 0, 'The reference layout must be stable.');
    limits = [0.88 * base.coverage, 0.73 * base.edge];
    severe = [0.75 * base.coverage, 0.60 * base.edge];
    target = ceil(0.7*n);
    p = retention(base.rho,target);

    % The calibrated count is an expectation. Remove repeated masks while
    % retaining draw order for the early stopping rule in Algorithm 1.
    masks = rand(n,draws) < p;
    [~, first] = unique(masks.', 'rows', 'first');
    bestEdge = base;
    bestCoverage = base;
    lower = 0;
    upper = n;
    failures = zeros(n,1);
    evaluated = 0;
    for j = sort(first(:)).'
        mask = masks(:,j);
        count = nnz(mask);
        if count <= lower || count > upper, continue; end
        a = ndi.solve(s,c,mask,1);
        evaluated = evaluated + 1;
        if acceptable(a,limits)
            if count < upper
                bestEdge = a;
                bestCoverage = a;
                upper = count;
            else
                if a.edge > bestEdge.edge, bestEdge = a; end
                if a.coverage > bestCoverage.coverage, bestCoverage = a; end
            end
        elseif a.coverage <= severe(1) || a.edge <= severe(2)
            failures(count) = failures(count) + 1;
            if failures(count) >= 50, lower = count; end
        end
    end

    % Greedy selection re-ranks loads after every accepted removal.
    greedy = base;
    while nnz(greedy.active) > 1
        mask = greedy.active;
        loadBySite = greedy.rho;
        loadBySite(~mask) = Inf;
        [~, drop] = min(loadBySite);
        mask(drop) = false;
        candidate = ndi.solve(s,c,mask,1);
        if ~acceptable(candidate,limits), break; end
        greedy = candidate;
    end

    out = struct('baseline',base,'edgePriority',bestEdge, ...
        'coveragePriority',bestCoverage,'greedy',greedy,'sites',s.sites, ...
        'retention',p,'expectedSites',target,'limits',limits, ...
        'evaluated',evaluated,'draws',draws,'seed',seed);
    if nargout == 0
        fprintf('Policy              Sites  Coverage    T05 (Mbit/s)\n');
        for key = {'baseline','edgePriority','coveragePriority','greedy'}
            a = out.(key{1});
            fprintf('%-19s %4d   %6.2f%%     %8.3f\n',key{1}, ...
                nnz(a.active),100*a.coverage,a.edge/1e6);
        end
    end
end

function yes = acceptable(a,limits)
    yes = a.stable && a.coverage >= limits(1) && a.edge >= limits(2);
end

function p = retention(rho,target)
% Eq. (17). Calibrate sum(min(1,xi*rho)) by bisection on the active support.
    positive = rho(rho>0);
    if numel(positive) < target
        error('ICC:Support','Too few loaded cells. Increase the spatial grid size.');
    end
    lo = 0;
    hi = 1/min(positive);
    for k = 1:64
        mid = (lo+hi)/2;
        if sum(min(1,mid*rho)) < target
            lo = mid;
        else
            hi = mid;
        end
    end
    p = min(1,hi*rho);
end

function [s,c] = makeScenario()
% A homogeneous Poisson layout conditioned on 14 sites in a finite square.
% A fixed grid replaces integrals over locations. Single-stream Rayleigh
% channel norms replace the full ray model. All powers below are in watts.
    c = ndi_config();
    c.side = 1600;
    c.grid = 20;
    c.tx = 64;
    c.rx = 1;
    c.layers = 1;
    c.draws = 24;
    c.bandwidth = 90e6;
    c.transmit = 10^((52.55-30)/10);
    c.noise = 10^((-94.46-30)/10);
    c.threshold = 10^(-4/10);
    c.tolerance = 1e-6;
    s.sites = c.side * rand(14,2);
    [x,y] = meshgrid(((1:c.grid)-0.5) * c.side/c.grid);
    s.xy = [x(:), y(:)];
    s.d2 = (x(:)-s.sites(:,1)').^2 + (y(:)-s.sites(:,2)').^2;
    reference = 10^((-32.5-20*log10(3.5))/10);
    pathGain = @(d2) reference * (d2 + (50-1.5)^2).^(-3.52/2);
    shadowDb = 4*randn(size(s.d2));
    s.gain = pathGain(s.d2) .* 10.^(shadowDb/10);

    % Eq. (19). Integrate expected interference from the surrounding ring
    % by midpoint quadrature, with site density in m^-2 and 4 dB shadowing.
    step = 50;
    axisM = (-400 + step/2):step:(c.side + 400 - step/2);
    [xx,yy] = meshgrid(axisM);
    outside = xx<0 | xx>c.side | yy<0 | yy>c.side;
    outer2 = (x(:)-xx(outside).').^2 + (y(:)-yy(outside).').^2;
    meanShadow = exp(0.5*(4*log(10)/10)^2);
    c.noise = c.noise + c.transmit * 4.93e-6 * step^2 * meanShadow ...
                         * sum(pathGain(outer2),2);

    s.demand = repmat(60*c.side^2/numel(x),numel(x),1); % 60 Mbit/s/km^2
    % For unit-variance complex Gaussian channels, |h_m|^2 is Exp(1).
    s.singular = sqrt(sum(-log(max(realmin,rand(numel(x),c.tx,c.draws))),2));
end
