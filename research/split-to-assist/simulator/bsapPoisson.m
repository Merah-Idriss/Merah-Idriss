function count = bsapPoisson(lambda)
%BSAPPOISSON Toolbox-free exact Poisson sampling using independent increments.
% Splitting a large mean into pieces avoids exponential underflow. The sum
% remains Poisson with the requested mean; it is not a Gaussian approximation.
validateattributes(lambda, {'numeric'}, {'real','finite','nonnegative'});
count = zeros(size(lambda));
for j = 1:numel(lambda)
    if lambda(j) == 0, continue; end
    pieces = max(1, ceil(lambda(j)/30));
    partMean = lambda(j)/pieces;
    total = 0;
    for b = 1:pieces
        logProduct = 0;
        k = 0;
        while logProduct > -partMean
            k = k + 1;
            logProduct = logProduct + log(rand);
        end
        total = total + k - 1;
    end
    count(j) = total;
end
end
