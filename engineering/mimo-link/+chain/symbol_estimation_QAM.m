function decided = symbol_estimation_QAM(z,b,nb_symb)
%SYMBOL_ESTIMATION_QAM Nearest raw QAM point by separable axis slicing.
    if nargin == 3 && size(z,1) ~= nb_symb
        error('chain:SymbolCount','Check the number of symbols in each frame.');
    end
    if ~ismember(b,[2 4]), error('chain:QAM','Choose 2 or 4 bits per symbol.'); end
    I = real(z); Q = imag(z);
    decided = (2*(I >= 0)-1) .* (1 + 2*(b==4)*(abs(I)>2)) ...
         + 1i*(2*(Q >= 0)-1) .* (1 + 2*(b==4)*(abs(Q)>2));
end
