function gains = computeLinkGains(net,ue,ch,p,phy,mode,precoder,theta)
%COMPUTELINKGAINS Beam gains in W, common physical channels across scenarios.
% interference rows flatten U-by-F, columns enumerate transmitters.
T=numel(net.isBS); F=p.N_MC; U=ue.n;
gains.signal=zeros(phy.links.n,F,p.compute.precision);
gains.interference=zeros(U*F,T,p.compute.precision);
for t=1:T
    rows=phy.users{t};
    if isempty(rows), continue; end
    users=phy.links.ue(rows); M=net.txM(t);
    H=reshape(ch.H{t}(:,users,:),M,numel(users),F);
    Hhat=reshape(ch.Hhat{t}(:,users,:),M,numel(users),F);
    if strcmp(precoder,'MF')
        W=Hhat;
    else
        if strcmp(p.statistical.activityWeights,'reference')
            q=p.statistical.referenceLoad*ones(T,1);
        else
            q=theta;
        end
        Q=reshape(double(phy.Rbar{mode,t})*q,M,M);
        Q=(Q+Q')/2+(phy.noiseW/net.txPower(t))*eye(M);
        ridge=p.statistical.relativeRidge*max(real(trace(Q))/M,realmin);
        Q=Q+ridge*eye(M);
        % One factorization per array/configuration, all UE/fading RHS at once.
        [L,flag]=chol(Q,'lower');
        B=double(reshape(Hhat,M,[]));
        if flag==0, W=L'\(L\B); else, W=Q\B; end
        W=reshape(cast(W,p.compute.precision),M,numel(users),F);
    end
    norms=sqrt(sum(abs(W).^2,1));
    % Continuous channels almost surely nonzero; deterministic zero fallback.
    bad=(norms==0);
    if any(bad(:))
        W(1,:,:)=W(1,:,:)+cast(bad,p.compute.precision);
        norms=sqrt(sum(abs(W).^2,1));
    end
    W=W./norms;
    D=reshape(abs(sum(conj(H).*W,1)).^2,numel(users),F);
    gains.signal(rows,:)=net.txPower(t)*D;
    scheduled=phy.schedule{mode}(t,:);
    if ~any(scheduled), continue; end
    [found,j]=ismember(scheduled,users);
    assert(all(found),'Scheduled UE not in local beam set.');
    linear=j+(0:F-1)*numel(users);
    allW=reshape(W,M,[]);
    Wsel=reshape(allW(:,linear),M,1,F);
    if p.compute.usePageFunctions && (exist('pagemtimes','builtin') || exist('pagemtimes','file'))
        cross=reshape(abs(pagemtimes(ch.H{t},'ctranspose',Wsel,'none')).^2,U,F);
    else
        cross=reshape(abs(sum(conj(ch.H{t}).*Wsel,1)).^2,U,F);
    end
    gains.interference(:,t)=net.txPower(t)*cross(:);
end
end
