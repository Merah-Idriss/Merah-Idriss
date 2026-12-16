function [owner, distanceSquared] = bsapNearestOwner(bsXY, xy)
%BSAPNEARESTOWNER Nearest padded BS, with bounded temporary matrix size.
if size(bsXY,2) ~= 2 || size(xy,2) ~= 2 || isempty(bsXY)
    error('BSAP:NearestOwnerInput', 'Expected nonempty N-by-2 BSs and U-by-2 query points.');
end
n = size(xy,1);
owner = zeros(n,1);
distanceSquared = zeros(n,1);
blockSize = max(1, floor(1e6/size(bsXY,1)));
for first = 1:blockSize:n
    ids = first:min(n,first+blockSize-1);
    d2 = bsxfun(@minus, xy(ids,1), bsXY(:,1).').^2 + ...
         bsxfun(@minus, xy(ids,2), bsXY(:,2).').^2;
    [distanceSquared(ids), owner(ids)] = min(d2, [], 2);
end
end
