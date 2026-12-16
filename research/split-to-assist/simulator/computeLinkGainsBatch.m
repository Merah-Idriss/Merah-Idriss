function gains = computeLinkGainsBatch(net,ue,ch,p,phy,mode,theta)
%COMPUTELINKGAINSBATCH Statistical beams for multiple load states at once.
% MATLAB2025: pagemldivide batches the Q_s solves, and pagemtimes batches
% scheduled-beam projections over MC draws AND configuration pages.
% Each array has its own antenna count, so arrays remain a small outer loop.
B=size(theta,2); T=numel(net.isBS); F=p.N_MC; U=ue.n; L=phy.links.n;
gains.signal=zeros(L,F,B,p.compute.precision);
gains.interference=zeros(U*F,T,B,p.compute.precision);
native=p.compute.usePageFunctions && ...
    (exist('pagemldivide','builtin') || exist('pagemldivide','file'));
if ~native
    for b=1:B
        g=computeLinkGains(net,ue,ch,p,phy,mode,'statistical',theta(:,b));
        gains.signal(:,:,b)=g.signal;
        gains.interference(:,:,b)=g.interference;
    end
    return
end
for t=1:T
    rows=phy.users{t};
    if isempty(rows), continue; end
    users=phy.links.ue(rows); M=net.txM(t); V=numel(users);
    q=theta;
    if strcmp(p.statistical.activityWeights,'reference')
        q(:)=p.statistical.referenceLoad;
    end
    Q=reshape(double(phy.Rbar{mode,t})*q,M,M,B);
    Q=(Q+conj(permute(Q,[2 1 3])))/2;
    Q=Q+(phy.noiseW/net.txPower(t))*reshape(eye(M),M,M,1);
    diagonal=reshape(Q, M*M,B);
    traceQ=sum(diagonal(1:M+1:end,:),1);
    ridge=p.statistical.relativeRidge*max(real(traceQ)/M,realmin);
    Q=Q+reshape(eye(M),M,M,1).*reshape(ridge,1,1,B);
    RHS=double(reshape(ch.Hhat{t}(:,users,:),M,V*F));
    W=pagemldivide(Q,RHS); %2-D RHS expands across all covariance pages
    W=reshape(cast(W,p.compute.precision),M,V,F,B);
    norms=sqrt(sum(abs(W).^2,1)); bad=norms==0;
    if any(bad(:))
        W(1,:,:,:)=W(1,:,:,:)+cast(bad,p.compute.precision);
        norms=sqrt(sum(abs(W).^2,1));
    end
    W=W./norms;
    H=reshape(ch.H{t}(:,users,:),M,V,F,1);
    desired=reshape(abs(sum(conj(H).*W,1)).^2,V,F,B);
    gains.signal(rows,:,:)=net.txPower(t)*desired;
    scheduled=phy.schedule{mode}(t,:);
    if ~any(scheduled), continue; end
    [found,j]=ismember(scheduled,users);
    assert(all(found),'Scheduled UE missing from statistical beam set.');
    chosen=j+(0:F-1)*V;
    flat=reshape(W,M,V*F,B);
    Wsel=reshape(flat(:,chosen,:),M,1,F,B);
    Hall=reshape(ch.H{t},M,U,F,1);
    if exist('pagemtimes','builtin') || exist('pagemtimes','file')
        cross=pagemtimes(Hall,'ctranspose',Wsel,'none');
        cross=reshape(abs(cross).^2,U*F,1,B);
    else
        cross=reshape(abs(sum(conj(Hall).*Wsel,1)).^2,U*F,1,B);
    end
    gains.interference(:,t,:)=net.txPower(t)*cross;
end
end
