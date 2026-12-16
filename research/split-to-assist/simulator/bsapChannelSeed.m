function seed = bsapChannelSeed(varargin)
%BSAPCHANNELSEED Stable, local seed without changing the caller's RNG.
% Numeric arguments are serialized with full double precision.  A separator
% prevents keys such as [1,23] and [12,3] from being confused.
h = 216613626;
prime = 2147483647;
for k = 1:nargin
    a = varargin{k};
    if isnumeric(a) || islogical(a)
        key = mat2str(double(a),17);
    elseif ischar(a)
        key = a;
    elseif isstring(a)
        key = char(a);
    else
        error('BSAP:ChannelSeed','Unsupported channel seed key.');
    end
    for j = 1:numel(key)
        h = mod(131*h + double(key(j)),prime);
    end
    h = mod(131*h+255,prime);
end
seed = floor(h);
end
