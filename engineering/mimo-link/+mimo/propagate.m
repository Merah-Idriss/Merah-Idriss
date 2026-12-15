function Y = propagate(X,H)
%PROPAGATE Apply the block's flat channel at every waveform sample.
%   Y(t,r,f) = sum_j H(r,j,f) X(t,j,f), without conjugation.
    [N,nt,F] = size(X);
    if size(H,2) ~= nt || size(H,3) ~= F
        error('mimo:ChannelShape','Transmit antennas or frame counts disagree.');
    end
    Y = zeros(N,size(H,1),F);
    for r = 1:size(H,1)
        for j = 1:nt
            Y(:,r,:) = Y(:,r,:) + X(:,j,:).*H(r,j,:);
        end
    end
end
