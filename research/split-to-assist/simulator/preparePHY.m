function phy = preparePHY(net,ue,ch,p,cfg)
%PREPAREPHY Quantities shared by all fixed points for one shadowing field.
phy.links=buildLinks(net,ue,cfg);
T=numel(net.isBS); F=p.N_MC;
if isfield(p,'activity') && isfield(p.activity,'upperBound') && ...
        strcmp(p.activity.upperBound,'markov_rates')
    % Count each positive-fraction subfile arrival once. Fraction magnitudes
    % affect service requirements, not arrival counts. These are the same
    % represented areas as the queue-load quadrature, including supplements.
    requestIntensity=double(p.traffic.rho_d)/double(p.traffic.meanFileBits);
    requestArea=phy.links.map*(double(phy.links.areaWeight(:)).*...
        double(phy.links.fraction>0));
    phy.requestRate=requestIntensity*requestArea;
    phy.partnerRequestRatio=zeros(phy.links.n,numel(cfg));
    paired=find(phy.links.partner>0);
    ownArea=requestArea(phy.links.tx(paired),:);
    otherArea=requestArea(phy.links.partner(paired),:);
    ratio=zeros(size(ownArea));
    positive=ownArea>0;
    ratio(positive)=otherArea(positive)./ownArea(positive);
    ratio(~positive & otherArea>0)=Inf;
    % The common request intensity cancels in the ratio. Using areas also
    % keeps the zero-traffic fixed-point initialization well defined.
    phy.partnerRequestRatio(paired,:)=ratio;
end
phy.noiseW=10^((p.noise_dBm-30)/10);
[phy.exteriorW,phy.exteriorInfo]=exteriorInterference(net,ue,p);
phy.users=cell(T,1);
for t=1:T, phy.users{t}=find(phy.links.tx==t); end
% Common uniforms: schedule changes with candidate set, never with activity.
old=rng; cleaner=onCleanup(@()rng(old)); %#ok<NASGU>
rng(mod(double(p.seed)+104729*double(net.id)+13007*double(ue.realization)+71,2^32-1),'twister');
uniform=rand(T,F);
phy.schedule=cell(3,1); phy.Rbar=cell(3,T); phy.MFgains=cell(3,1);
phy.statFixedGains=cell(3,1);
for mode=unique([cfg.mode])
    selected=zeros(T,F);
    gridMembership=sparse(numel(net.grid.bs),T);
    for t=1:T
        list=phy.users{t}; candidates=phy.links.ue(list);
        if t<=net.nBS
            keep=true(size(candidates));
            if mode==1, keep=ue.ap(candidates)==0; end
            g=net.grid.bs(:)==t;
            if mode==1, g=g & net.grid.ap(:)==0; end
        else
            keep=(mode~=3)*true(size(candidates));
            g=net.grid.ap(:)==t-net.nBS;
            if mode==3, g(:)=false; end
        end
        candidates=candidates(logical(keep));
        if ~isempty(candidates)
            w=ue.areaWeight(candidates); c=cumsum(w(:))/sum(w);
            % Small T loop, all fading draws sampled together.
            idx=1+sum(uniform(t,:)>c,1);
            selected(t,:)=candidates(idx);
        end
        ids=find(g);
        if ~isempty(ids)
            w=net.grid.area(ids); w=w(:)/sum(w);
            gridMembership(ids,t)=w;
        end
    end
    phy.schedule{mode}=selected;
    for t=1:T
        M=net.txM(t);
        if isempty(ch.RhatGrid{t})
            phy.Rbar{mode,t}=zeros(M*M,T,p.compute.precision);
        else
            % Sparse weighted grid quadrature, outgoing covariances at arrayt.
            R=reshape(ch.RhatGrid{t},M*M,[]);
            B=double(R)*gridMembership;
            B(:,t)=0; % No intra-cell simultaneous SU stream
            phy.Rbar{mode,t}=cast(full(B),p.compute.precision);
        end
    end
    if any(strcmp({cfg.precoder},'MF'))
        phy.MFgains{mode}=computeLinkGains(net,ue,ch,p,phy,mode,'MF',[]);
    end
    if any(strcmp({cfg.precoder},'statistical')) && ...
            strcmp(p.statistical.activityWeights,'reference')
        phy.statFixedGains{mode}=computeLinkGains(net,ue,ch,p,phy,mode,'statistical',[]);
    end
end
end
