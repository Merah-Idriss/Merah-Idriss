function [C,SINR] = evaluatePHY(gains,theta,cfg,columns,phy,ue,p)
%EVALUATEPHY Batched shared MF gains or page-wise statistical gains.
L=phy.links.n; F=p.N_MC; K=numel(columns); T=size(theta,1);
N=ue.n*F; pages=size(gains.interference,3);
assert(pages==1 || pages==K,'Beam/configuration page counts differ.');
if pages==1
    inter=double(gains.interference)*theta;
elseif p.compute.usePageFunctions && ...
        (exist('pagemtimes','builtin') || exist('pagemtimes','file'))
    inter=pagemtimes(double(gains.interference),reshape(theta,T,1,K));
else
    inter=sum(double(gains.interference).*reshape(theta,1,T,K),2);
end
inter=reshape(inter,ue.n,F,K);
den=inter(phy.links.ue,:,:)+reshape(phy.exteriorW(phy.links.ue)+phy.noiseW,L,1,1);
localIdx=phy.links.ue+(0:F-1)*ue.n;
offset=reshape((0:pages-1)*N*T,1,1,pages);
ownIndex=reshape(localIdx+(phy.links.tx-1)*N,L,F,1)+offset;
ownPower=double(reshape(gains.interference(ownIndex),L,F,pages));
r=theta(phy.links.tx,:);
den=den-ownPower.*reshape(r,L,1,K);
partner=phy.links.partner;
hasPartner=find(partner>0);
if ~isempty(hasPartner)
    partnerIndex=reshape(localIdx(hasPartner,:)+(partner(hasPartner)-1)*N,...
        numel(hasPartner),F,1)+offset;
    partnerPower=double(reshape(gains.interference(partnerIndex),numel(hasPartner),F,pages));
    q=theta(partner(hasPartner),:); rp=r(hasPartner,:);
    activities={cfg(columns).activity}; shared=[cfg(columns).mode]==2;
    known=ismember(activities,{'one','upper','zero','marginal','lower'});
    assert(all(known | ~shared),'Unknown conditional activity choice.');
    % Correct every configuration simultaneously, retaining marginal activity
    % at endpoints where a zero-fraction link is not a co-serving stream.
    a=q;
    a(:,shared & strcmp(activities,'one'))=1;
    a(:,shared & strcmp(activities,'zero'))=0;
    lower=shared & strcmp(activities,'lower');
    a(:,lower)=conditionalActivity('lower',rp(:,lower),q(:,lower));
    upper=shared & strcmp(activities,'upper');
    upperMode='load_dependent';
    if isfield(p,'activity') && isfield(p.activity,'upperBound')
        upperMode=p.activity.upperBound;
    end
    if any(strcmp(upperMode,{'workload','quiet_input'})) && any(upper)
        assert(isfield(phy,'workloadActivity') && ...
            isequal(size(phy.workloadActivity),[L,numel(cfg)]),...
            'BSAP:WorkloadActivityState',...
            'The workload upper bound requires a joint fixed-point activity state.');
        state=phy.workloadActivity(hasPartner,columns(upper));
        assert(all(isfinite(state(:))) && all(state(:)>=0 & state(:)<=1),...
            'BSAP:WorkloadActivityState','Invalid workload activity iterate.');
        a(:,upper)=state;
    elseif strcmp(upperMode,'markov_rates') && any(upper)
        assert(isfield(phy,'partnerRequestRatio') && ...
            isequal(size(phy.partnerRequestRatio),[L,numel(cfg)]),...
            'BSAP:MarkovRatesActivityContext',...
            'The request-rate Markov upper requires the prepared arrival-rate ratios.');
        ratio=phy.partnerRequestRatio(hasPartner,columns(upper));
        a(:,upper)=conditionalActivity('upper',rp(:,upper),q(:,upper),...
            upperMode,ratio);
    elseif any(upper)
        a(:,upper)=conditionalActivity('upper',rp(:,upper),q(:,upper),upperMode);
    end
    den(hasPartner,:,:)=den(hasPartner,:,:)+...
        reshape(a-q,numel(hasPartner),1,K).*partnerPower;
end
% max below only protects roundoff after subtracting own activity contribution.
den=max(den,phy.noiseW);
SINR=reshape(double(gains.signal),L,F,pages)./den;
C=p.rateEfficiency*p.BW*reshape(mean(log2(1+SINR),2),L,K);
end
