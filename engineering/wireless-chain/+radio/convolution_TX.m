function signal = convolution_TX(symbols,g,sps)
%CONVOLUTION_TX Upsample along time, keep both pulse tails (Session 3).
%   Layout is time x antennas x frames. Never filter across a frame boundary.
    T = size(symbols,1);
    up = zeros((T-1)*sps+1, size(symbols,2)*size(symbols,3));
    up(1:sps:end,:) = reshape(symbols,T,[]);
    shaped = conv2(up,g(:),'full');
    signal = reshape(shaped,[],size(symbols,2),size(symbols,3));
end
