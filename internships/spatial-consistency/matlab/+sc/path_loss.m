function lossDb = path_loss(distanceM, carrierHz)
%PATH_LOSS First-slope UMi LOS expression used in the internship exercise.
%   This is a single-slope model, extrapolated outside the reference range.
    validateattributes(distanceM, {'double'}, {'real','finite','positive'});
    validateattributes(carrierHz, {'double'}, {'real','scalar','finite','positive'});
    lossDb = 32.4 + 21*log10(distanceM) + 20*log10(carrierHz / 1e9);
end
