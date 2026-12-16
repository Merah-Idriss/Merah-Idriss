function symbols = convolution_RX(signal,g,sps,nb_symb)
%CONVOLUTION_RX Matched filter, compensate the TX + RX delay, then sample.
%   Both delays are included here, so the caller should not crop again.
    if nargin < 4, nb_symb = 1 + (size(signal,1)-numel(g))/sps; end
    if size(signal,1) ~= (nb_symb-1)*sps + numel(g) || mod(nb_symb,1) ~= 0
        error('radio:WaveformLength','Expected full TX pulse tails.');
    end
    flat = reshape(signal,size(signal,1),[]);
    % Valid convolution takes the first output at full-convolution index L.
    mf = conv2(flat,conj(flipud(g(:))),'valid');
    symbols = reshape(mf(1:sps:end,:),nb_symb,size(signal,2),size(signal,3));
end
