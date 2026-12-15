function state = solve_load(gain, demand, bandwidth, beamGain, noise, threshold)
%SOLVE_LOAD Activity fixed point on a discrete service area.
%   GAIN(k,j) is normalized received power at pixel k from site j.
%   DEMAND is Mbit/s per pixel. BANDWIDTH is MHz. THRESHOLD is linear.
%   The example uses strongest-gain association and a scalar desired beam.
    validateattributes(gain,{'double'},{'2d','nonempty','real','finite','positive'});
    [n,b] = size(gain);
    validateattributes(demand,{'double'},{'vector','numel',n,'nonnegative','finite','real'});
    validateattributes([bandwidth beamGain noise threshold],{'double'}, ...
        {'numel',4,'positive','finite','real'});
    demand = demand(:);
    assert(sum(demand)>0,'A demand-weighted quantile needs positive total demand.');
    [signal,server] = max(gain,[],2);
    cross = gain;
    cross(sub2ind([n b],(1:n)',server)) = 0; % exclude the serving site
    rho = zeros(b,1);
    for it = 1:500
        sinr = beamGain*signal ./ (noise + cross*rho);
        peak = bandwidth*log2(1 + sinr);
        work = accumarray(server,demand./peak,[b 1]);
        target = min(1,work);
        residual = norm(target-rho,Inf);
        if residual <= 1e-9, break; end
        rho = .5*(rho+target);
    end
    assert(residual <= 1e-9,'Load iteration failed to converge.');
    % Capping is appropriate for interference. Stability uses uncapped work.
    rate = peak.*max(0,1-work(server));
    [sorted,order] = sort(rate);
    idx = find(cumsum(demand(order)) >= .05*sum(demand),1);
    state = struct('offered',work,'activity',rho,'stable',all(work<1), ...
        'coverage',mean(sinr>=threshold),'edge',sorted(idx),'rate',rate, ...
        'server',server,'residual',residual,'steps',it);
end
