function dnn = nearestNeighborDistance(bsXY)
%NEARESTNEIGHBORDISTANCE Distance to closest other BS.
N = size(bsXY,1);
if N <= 1
    dnn = inf(N,1);
    return;
end
D = sqrt((bsXY(:,1) - bsXY(:,1).').^2 + (bsXY(:,2) - bsXY(:,2).').^2);
D(1:N+1:end) = inf;
dnn = min(D, [], 2);
end
