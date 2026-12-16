function [estimateDeg, score] = match(dict, received, pilots)
%MATCH Fit one signature per known pilot row and search the angular grid.
%   Without pilots, each column is a separate single-source observation.
    if size(received,1) ~= size(dict.signatures,1) || isempty(received)
        error('doa:Observations', 'Each column must span the dictionary frequencies.');
    end
    if nargin == 3
        validateattributes(pilots, {'double'}, {'2d','finite','nonempty'});
        if size(pilots,2) ~= size(received,2) || rank(pilots) < size(pilots,1)
            error('doa:Pilots', 'Use independent pilot rows with one column per slot.');
        end
        % Solve X = A*S in the least-squares sense, preserving complex phase.
        received = received / pilots;
    end
    score = abs(dict.signatures' * doa.normalise(received));
    [~, idx] = max(score, [], 1);
    estimateDeg = dict.thetaDeg(idx);
end
