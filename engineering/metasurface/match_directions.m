function [index,score] = match_directions(dictionary,pilots,observed)
% MATCH_DIRECTIONS Estimate a frequency signature per source, then match it.
% D is frequencies x angles, S is sources x slots and Y is frequencies x slots.
assert(size(dictionary,1)==size(observed,1) && size(pilots,2)==size(observed,2));
assert(rank(pilots)==size(pilots,1),'The pilot rows must be independent.');
response = observed/pilots;
a = sqrt(sum(abs(dictionary).^2,1));
b = sqrt(sum(abs(response).^2,1));
assert(all(a>0) && all(b>0),'Cannot normalize a zero signature.');
score = abs((dictionary./a)'*(response./b));
[~,index] = max(score,[],1);
end
