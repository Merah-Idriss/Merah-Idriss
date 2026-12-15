function bits = demapping_QAM(s,b,nb_symb)
%DEMAPPING_QAM Invert the Session 1 labels after hard decisions.
    if nargin == 3 && size(s,1) ~= nb_symb
        error('chain:SymbolCount','Check the number of symbols per frame.');
    end
    bits = false(size(s,1)*b,size(s,2));
    bits(1:b:end,:) = real(s) > 0;
    if b == 2
        bits(2:2:end,:) = imag(s) > 0;
    elseif b == 4
        bits(2:4:end,:) = abs(real(s)) == 1;
        bits(3:4:end,:) = imag(s) < 0;
        bits(4:4:end,:) = abs(imag(s)) == 1;
    else
        error('chain:QAM','Choose 2 or 4 bits per symbol.');
    end
end
