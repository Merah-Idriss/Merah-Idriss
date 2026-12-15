function rho = offeredLoad(peakRateBps,pointDemandBps,servingIndex,nBs)
%OFFEREDLOAD Uncapped service demand under the current interference.
demand = pointDemandBps(:);
rate = max(peakRateBps(:),realmin);
rho = accumarray(servingIndex(:),demand./rate,[nBs 1],@sum,0);
end
