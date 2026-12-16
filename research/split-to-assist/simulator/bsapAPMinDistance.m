function distance = bsapAPMinDistance(ap)
%BSAPAPMINDISTANCE Resolve the AP spacing in metres; explicit distance wins.
% Missing controls retain the old unthinned PPP for saved parameter structs.
factor = 0;
if isfield(ap,'minDistanceFactor') && ~isempty(ap.minDistanceFactor)
    factor = ap.minDistanceFactor;
    validateattributes(factor,{'numeric'},{'real','finite','scalar','nonnegative'});
end
validateattributes(ap.rAdmission,{'numeric'},{'real','finite','scalar','nonnegative'});
distance = factor*ap.rAdmission;
if isfield(ap,'minDistance') && ~isempty(ap.minDistance)
    distance = ap.minDistance;
    validateattributes(distance,{'numeric'},{'real','finite','scalar','nonnegative'});
end
if ~isfinite(distance)
    error('BSAP:APMinDistance','The resolved AP minimum distance must be finite.');
end
end
