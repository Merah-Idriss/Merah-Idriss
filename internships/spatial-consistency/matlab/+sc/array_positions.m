function xyz = array_positions(shape, wavelengthM)
%ARRAY_POSITIONS Centred uniform rectangular array in the local y-z plane.
%   Vertical index varies fastest. The original spacing is 0.4 wavelengths.
    [z,y] = ndgrid(0:shape(1)-1, 0:shape(2)-1);
    xyz = 0.4*wavelengthM * [zeros(1,numel(y)); ...
          y(:).' - (shape(2)-1)/2; z(:).' - (shape(1)-1)/2];
end
