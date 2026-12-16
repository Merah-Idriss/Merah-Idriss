function seed = bsapSeed(baseSeed, deployment, realization, stage)
%BSAPSEED Stable stage-specific seed, independent of call/worker order.
% Arithmetic stays below flintmax; no overflowing integer arithmetic is used.
if nargin < 4, stage = 'default'; end
if isnumeric(stage), stage = sprintf('%.0f', stage); end
if isstring(stage), stage = char(stage); end
validateattributes(baseSeed, {'numeric'}, {'real','finite','scalar','integer','nonnegative'});
validateattributes(deployment, {'numeric'}, {'real','finite','scalar','integer','nonnegative'});
validateattributes(realization, {'numeric'}, {'real','finite','scalar','integer','nonnegative'});
if ~ischar(stage), error('BSAP:SeedStage', 'stage must be text or numeric.'); end
key = sprintf('%.0f|%.0f|%.0f|%s', baseSeed, deployment, realization, stage);
modulus = 2147483647;
seed = 104729;
for k = 1:numel(key)
    seed = mod(131*seed + double(key(k)), modulus);
end
seed = double(seed);
end
