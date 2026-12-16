function signatures = select_angles(dict, angles)
%SELECT_ANGLES Fetch a signature for each requested direction without rounding.
    validateattributes(angles, {'double'}, {'vector','finite','real','nonempty'});
    [present, idx] = ismember(angles, dict.thetaDeg);
    if ~all(present)
        error('doa:OffGrid', 'Choose a polar angle on the sampled grid.');
    end
    signatures = dict.signatures(:,idx);
end
