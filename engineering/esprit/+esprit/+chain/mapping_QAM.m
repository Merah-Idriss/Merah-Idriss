function s = mapping_QAM(bits, b, nb_bit)
%MAPPING_QAM Original Session 1 Gray labels. Each column holds one frame.
%   Return raw levels (+/-1 or +/-1, +/-3). Normalize at the MIMO boundary.
    if isvector(bits), bits = bits(:); end
    if nargin < 3, nb_bit = size(bits,1); end
    if ~ismember(b,[2 4]) || size(bits,1) ~= nb_bit || mod(nb_bit,b) ~= 0
        error('chain:BitCount','Expected complete QPSK or 16-QAM words per column.');
    end
    if any((bits(:) ~= 0) & (bits(:) ~= 1))
        error('chain:Bits','Use binary input.');
    end
    bits = double(bits);
    if b == 2
        s = (2*bits(1:2:end,:)-1) + 1i*(2*bits(2:2:end,:)-1);
    else
        % As in the lab, the first Q bit is 0 for positive quadrature.
        I = (2*bits(1:4:end,:)-1) .* (3-2*bits(2:4:end,:));
        Q = (1-2*bits(3:4:end,:)) .* (3-2*bits(4:4:end,:));
        s = I + 1i*Q;
    end
end
