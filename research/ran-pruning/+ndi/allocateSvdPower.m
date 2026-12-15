function powerW = allocateSvdPower(singularValues,noiseW,Ptx)
%ALLOCATESVDPOWER Water-fill ordered singular values, one channel per row.
[n,L] = size(singularValues);
if L==1
    powerW = repmat(Ptx,n,1);
    return;
end
% Cap costs of numerically zero modes, avoiding overflow and Inf-Inf.
inverseGain = min(noiseW./max(abs(singularValues).^2,realmin),realmax/(2*L));
mu = (Ptx+cumsum(inverseGain,2))./(1:L);
activeCount = sum(mu>inverseGain,2);
level = mu(sub2ind(size(mu),(1:n).',max(activeCount,1)));
powerW = max(level-inverseGain,0);
total = sum(powerW,2);
powerW = Ptx .* powerW ./ max(total,realmin);
% If the channel is too small to resolve the water level, use its best mode.
powerW(total==0,1) = Ptx;
end
