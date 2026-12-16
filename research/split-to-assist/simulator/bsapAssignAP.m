function [selected, admitted] = bsapAssignAP(net, xy, bs, p, assignmentSeed, initialCounts)
%BSAPASSIGNAP One admitted AP per point; fixed count-balanced assignment.
% Every point is eligible only for APs on edges of its nearest-BS cell.
% Uniquely eligible points are assigned first. Overlap points use a seeded
% order, current assigned counts, then deterministic nominal received power.
n = size(xy,1);
bs = bs(:);
if nargin < 6 || isempty(initialCounts), initialCounts = zeros(net.nAP,1); end
initialCounts = initialCounts(:);
if numel(initialCounts) ~= net.nAP || any(~isfinite(initialCounts)) || any(initialCounts < 0)
    error('BSAP:InitialAssignmentCounts','Expected one nonnegative initial count per AP.');
end
selected = zeros(n,1);
if numel(bs) ~= n, error('BSAP:AssignmentSize', 'One BS owner is required per point.'); end
row = zeros(0,1); col = zeros(0,1);
r2 = p.ap.rAdmission^2;
for z = 1:net.nAP
    % Local id 0 denotes a padded neighbor, never an eligible UE owner.
    adjacent = bs>0 & ((bs == net.apAdjacentBS(z,1)) | (bs == net.apAdjacentBS(z,2)));
    d2 = sum(bsxfun(@minus, xy, net.apXY(z,:)).^2, 2);
    ids = find(adjacent & d2 <= r2 + 1e-10*max(1,r2));
    row = [row; repmat(z,numel(ids),1)]; %#ok<AGROW>
    col = [col; ids]; %#ok<AGROW>
end
admitted = sparse(row, col, true(size(row)), net.nAP, n);
if n == 0 || net.nAP == 0, return; end
degree = full(sum(admitted ~= 0,1)).';
uniqueIds = find(degree == 1);
if ~isempty(uniqueIds)
    [z, k] = find(admitted(:,uniqueIds));
    selected(uniqueIds(k)) = z;
end
assigned = selected(selected > 0);
counts = initialCounts;
% A scalar unassigned point yields a 0-by-0 index array in MATLAB.
% Leave the counts unchanged when no uniquely eligible point was assigned.
if ~isempty(assigned)
    counts = counts + accumarray(assigned(:), ones(numel(assigned),1), [net.nAP,1], @sum, 0);
end
previous = rng;
restore = onCleanup(@() rng(previous)); %#ok<NASGU>
rng(assignmentSeed, 'twister');
% Permuting all points preserves their relative order if eligibility changes.
order = randperm(n);
order = order(degree(order) > 1);
for k = 1:numel(order)
    u = order(k);
    candidates = find(admitted(:,u));
    candidates = candidates(counts(candidates) == min(counts(candidates)));
    if numel(candidates) > 1
        horizontalSquared = sum(bsxfun(@minus,net.apXY(candidates,:),xy(u,:)).^2,2);
        d2 = sqrt(horizontalSquared);
        d3 = sqrt(horizontalSquared+(p.h_AP-p.h_UT)^2);
        nominal = p.ap.powerW*bsapPathGain(d3,d2,p,'AP');
        [~, best] = max(nominal);
        z = candidates(best);
    else
        z = candidates(1);
    end
    selected(u) = z;
    counts(z) = counts(z) + 1;
end
end
