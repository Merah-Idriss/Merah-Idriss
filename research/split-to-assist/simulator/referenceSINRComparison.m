function ref = referenceSINRComparison(net,job,p,omegaReference,shadowIndex)
%REFERENCESINRCOMPARISON Isolate direct conditional-activity effect.
% For each precoder solve the marginal reference, then freeze its loads AND
% beams while varying activity coefficients (no new statistical beam solve).
if nargin<5, shadowIndex=1; end
assert(omegaReference>0 && omegaReference<1,'Reference split must be interior.');
loaded=load(job.cacheFile,'base','signature');
assert(isequaln(loaded.signature,channelCacheSignature(net,job.ue,p)),'Stale channel cache.');
ch=shadowingRealization(net,job.ue,loaded.base,p,shadowIndex);
pr=p; pr.omega=omegaReference; pr.activities={'marginal'};
referenceCfg=makeConfigurations(pr);
sol=FixedPointIterations(net,job.ue,ch,pr,referenceCfg);
pc=p; pc.omega=omegaReference;
cfg=makeConfigurations(pc);
phy=preparePHY(net,job.ue,ch,pc,cfg);
ref.cfg=cfg; ref.theta=sol.theta; ref.referenceFeasible=sol.feasible;
ref.cdf=nan(numel(p.metrics.sinrGridDB),numel(cfg),2);
for ip=1:numel(p.precoders)
    theta=sol.theta(:,ip);
    gains=computeLinkGains(net,job.ue,ch,p,phy,2,p.precoders{ip},theta);
    for k=find([cfg.precoderIndex]==ip)
        [~,S]=evaluatePHY(gains,theta,cfg,k,phy,job.ue,p);
        for kind=1:2
            rows=job.ue.observe(phy.links.ue)&job.ue.ap(phy.links.ue)>0 & ...
                (phy.links.isBS==(kind==1));
            v=S(rows,:);
            if ~isempty(v)
                ref.cdf(:,k,kind)=empiricalCDF(10*log10(max(v(:),realmin)),p.metrics.sinrGridDB);
            end
        end
    end
end
ref.gridDB=p.metrics.sinrGridDB;
ref.linkNames={'BS','AP'};
end
