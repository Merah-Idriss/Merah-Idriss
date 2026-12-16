function [X, A] = propagation(S, Theta, M, alpha)
%PROPAGATION Superpose narrowband plane waves at a uniform linear array.
%   S is L-by-N, one row per source and one column per time sample.
%   Theta contains the L angles in degrees, in the same order as the rows.
%   X is M-by-N. The optional M-by-L matrix A contains the array responses.
%   This stage only mixes signals. Receiver noise is added separately.

    if ~isnumeric(S) || ~ismatrix(S) || isempty(S) || size(S, 1) ~= numel(Theta)
        error('esprit:SourceShape', 'Supply one nonempty row of S per angle.');
    end

    % Transpose without conjugating. Conjugation would reverse the angles.
    A = aVec(Theta, M, alpha).';
    X = A * S;
end
