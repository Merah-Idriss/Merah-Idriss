function tests_markov_rates
%TESTS_MARKOV_RATES Independent CTMC, spatial arrivals and actual PHY checks.
testStationaryEnvelope;
testLimits;
testSpatialRates;
testFrozenPHY;
testEquilibria;
testAbsentPartners;
fprintf(['tests_markov_rates passed (stationary ON/OFF chains, spatial request ' ...
    'rates, batching, endpoints, MF/statistical equilibria and final CDFs).\n']);
end

function testStationaryEnvelope
% Solve the four-state generator directly, independently of the formula.
for r=[.1 .5 .9]
    for q=[.2 .3 .8]
        for t=[.02 .2 1 4 100]
            bound=conditionalActivity('upper',r,q,'markov_rates',t);
            old=conditionalActivity('upper',r,q,'markov_envelope');
            assert(bound>=q-1e-12 && bound<=old+1e-12);
            if t~=1, assert(bound<old-1e-12); end
            for overlap=[0 .2 .7 1]
                [a,stationaryProbability]=stationaryActivity(r,q,1,t,overlap*min(1,t));
                assertClose(stationaryProbability(2)+stationaryProbability(4),r);
                assertClose(stationaryProbability(3)+stationaryProbability(4),q);
                assert(a<=bound+1e-11 && a>=q-1e-11);
                if overlap==1, assertClose(a,bound); end
                if overlap==0, assertClose(a,q); end
            end
        end
    end
end
assertClose(conditionalActivity('upper',.5,.3,'markov_rates',.2),.132/.37);
[r,q]=ndgrid(linspace(.03,.97,9));
assertClose(conditionalActivity('upper',r,q,'markov_rates',1),...
    conditionalActivity('upper',r,q,'markov_envelope'));
end

function testLimits
r=[.5 .5 .5 0 0 1 .5]; q=[.3 .3 0 .4 0 .3 1];
t=[0 Inf .2 0 Inf 1e300 1e-300];
assertClose(conditionalActivity('upper',r,q,'markov_rates',t),...
    [.3 .3 0 1 1 .3 1]);
assertClose(conditionalActivity('upper',.5,.3,'markov_rates',1e300),.3);
assertClose(conditionalActivity('upper',.5,.3,'markov_rates',1e-300),.3);
% All three arguments may expand; preserve singleton column dimensions.
r=[.2;.7]; q=[.1 .5 .8]; t=[.2 1 4];
a=conditionalActivity('upper',r,q,'markov_rates',t);
assert(isequal(size(a),[2 3]));
for i=1:2
    for j=1:3
        assertClose(a(i,j),stationaryActivity(r(i),q(j),1,t(j),min(1,t(j))));
    end
end
for bad={-1,NaN}
    failed=false;
    try, conditionalActivity('upper',.2,.3,'markov_rates',bad{1});
    catch, failed=true; end
    assert(failed,'Invalid request-rate ratios must not silently pass.');
end
failed=false;
try, conditionalActivity('upper',.2,.3,'markov_rates');
catch e, failed=strcmp(e.identifier,'BSAP:MarkovRatesActivityContext'); end
assert(failed,'The new option requires its spatial request-rate context.');
end

function testSpatialRates
[p,net,ue,ch]=fixture;
p.activities={'upper'}; p.precoders={'MF'};
p.omega=[0 .01 .2 .5 .99 1];
p.activity.endpointPolicy='physical'; cfg=makeConfigurations(p);
phy=preparePHY(net,ue,ch,p,cfg);
% Areas: assisted UE 2, unassisted UE 3. Parent requests have intensity rho/F.
expected=p.traffic.rho_d/p.traffic.meanFileBits*...
    [3 5 5 5 5 5;2 2 2 2 2 0];
assertClose(phy.requestRate,expected);
assertClose(phy.partnerRequestRatio(1,:),[2/3 .4 .4 .4 .4 0]);
assertClose(phy.partnerRequestRatio(2,:),zeros(1,6));
assertClose(phy.partnerRequestRatio(3,:),[1.5 2.5 2.5 2.5 2.5 Inf]);
% Uniform beams do not add subfile arrivals or alter area integration.
p.activity.endpointPolicy='uniform'; cfgU=makeConfigurations(p);
assert(all([cfgU.mode]==2));
phyU=preparePHY(net,ue,ch,p,cfgU);
assertClose(phy.requestRate,phyU.requestRate);
assertClose(phy.partnerRequestRatio,phyU.partnerRequestRatio);
% Only BS rates are used if no AP is assigned to any UE.
ue.ap(:)=0; net.grid.ap(:)=0;
phyNone=preparePHY(net,ue,ch,p,cfgU);
assertClose(phyNone.requestRate,p.traffic.rho_d/p.traffic.meanFileBits*...
    [5*ones(1,6);zeros(1,6)]);
assert(all(phyNone.partnerRequestRatio(:)==0));
end

function testFrozenPHY
[p,net,ue,ch]=fixture;
p.activities={'upper'}; p.precoders={'MF'}; p.omega=[0 .1 .5 .9 1];
for policy={'physical','uniform'}
    p.activity.endpointPolicy=policy{1}; cfg=makeConfigurations(p);
    phy=preparePHY(net,ue,ch,p,cfg);
    for mode=unique([cfg.mode])
        ids=find([cfg.mode]==mode); K=numel(ids);
        theta=repmat([.2;.1],1,K);
        % Endpoints with no AP traffic remain inactive in their own load.
        theta(2,[cfg(ids).omega]==1)=0;
        base=phy.MFgains{mode};
        for pages=[1 K]
            gains.signal=repmat(base.signal,1,1,pages);
            gains.interference=repmat(base.interference,1,1,pages);
            for native=[false true]
                p.compute.usePageFunctions=native;
                [C,S]=evaluatePHY(gains,theta,cfg,ids,phy,ue,p);
                expected=zeros(size(S));
                for j=1:K
                    for l=1:phy.links.n
                        u=phy.links.ue(l); tx=phy.links.tx(l);
                        for f=1:p.N_MC
                            den=phy.noiseW+phy.exteriorW(u);
                            for interferer=1:numel(net.isBS)
                                if interferer==tx, continue; end
                                a=theta(interferer,j);
                                if interferer==phy.links.partner(l) && mode==2
                                    ownRate=phy.requestRate(tx,ids(j));
                                    otherRate=phy.requestRate(interferer,ids(j));
                                    r=theta(tx,j); q=theta(interferer,j);
                                    if r==0
                                        a=1;
                                    elseif ownRate==0 || otherRate==0
                                        a=q;
                                    else
                                        a=stationaryActivity(r,q,ownRate,otherRate,...
                                            min(ownRate,otherRate));
                                    end
                                end
                                gain=double(gains.interference(u+(f-1)*ue.n,...
                                    interferer,min(j,pages)));
                                den=den+a*gain;
                            end
                            expected(l,f,j)=double(gains.signal(l,f,min(j,pages)))/den;
                        end
                    end
                end
                assertClose(S,expected);
                assertClose(C,p.rateEfficiency*p.BW*reshape(...
                    mean(log2(1+expected),2),phy.links.n,K));
            end
        end
    end
end
end

function testEquilibria
[p,net,ue,ch]=fixture;
p.activities={'upper','marginal','lower'};p.omega=[0 .1 .5 .9 1];
for policy={'physical','uniform'}
    p.activity.endpointPolicy=policy{1}; cfg=makeConfigurations(p);
    for native=[false true]
        p.compute.usePageFunctions=native;
        sol=FixedPointIterations(net,ue,ch,p,cfg);
        assert(all(sol.feasible) && all(sol.converged));
        assert(all(isfinite(sol.capacity(:))));
        phy=preparePHY(net,ue,ch,p,cfg);
        assertClose(sol.requestRate,phy.requestRate);
        assertClose(sol.partnerRequestRatio,phy.partnerRequestRatio);
        for k=1:numel(cfg)
            if strcmp(cfg(k).precoder,'MF')
                gains=phy.MFgains{cfg(k).mode};
            else
                gains=computeLinkGains(net,ue,ch,p,phy,cfg(k).mode,...
                    'statistical',sol.theta(:,k));
            end
            [C,S]=evaluatePHY(gains,sol.theta(:,k),cfg,k,phy,ue,p);
            assertClose(C,sol.capacity(:,k));
            positive=phy.links.fraction(:,k)>0;
            count=phy.links.toUE*double(positive);
            rows=find(positive & ue.observe(phy.links.ue));
            weight=1./count(phy.links.ue(rows)); sample=S(rows,:);
            expected=empiricalCDF(10*log10(sample(:)),p.metrics.sinrGridDB,...
                repmat(weight,p.N_MC,1));
            assertClose(sol.sinrSummary.cdf(:,k,4),expected);
        end
        one=find([cfg.omega]==1);
        assert(all(all(sol.theta(2,one)==0)));
        assert(all(all(sol.offeredLoad(2,one)==0)));
        assert(all(all(sol.effectiveLinkRate(3,one)==0)));
        assert(all(isnan(reshape(sol.sinrSummary.cdf(:,one,2),[],1))));
    end
end
end

function testAbsentPartners
[p,net,ue,ch]=fixture;
p.activities={'upper'};p.precoders={'MF'};p.omega=[0 .5 1];
ue.ap(:)=0; net.grid.ap(:)=0;
p.activity.endpointPolicy='physical'; cp=makeConfigurations(p);
sp=FixedPointIterations(net,ue,ch,p,cp);
p.activity.endpointPolicy='uniform'; cu=makeConfigurations(p);
su=FixedPointIterations(net,ue,ch,p,cu);
assert(all(sp.feasible) && all(su.feasible));
assertClose(sp.capacity,su.capacity); assertClose(sp.theta,su.theta);
% No AP exists in the deployment either.
net.nAP=0; net.isBS=true;net.txM=1;net.txPower=2;
ch.H=ch.H(1);ch.Hhat=ch.Hhat(1);ch.RhatGrid=ch.RhatGrid(1);
sol=FixedPointIterations(net,ue,ch,p,cu);
assert(all(sol.feasible));assert(isequal(size(sol.requestRate),[1 numel(cu)]));
assert(all(sol.partnerRequestRatio(:)==0));
end

function [a,stationaryProbability]=stationaryActivity(r,q,ls,lp,c)
ms=ls*(1-r)/r; mp=lp*(1-q)/q;
Q=[0 ls-c lp-c c;ms 0 0 lp;mp 0 0 ls;0 mp ms 0];
Q=Q-diag(sum(Q,2));
A=Q';A(end,:)=1;b=[0;0;0;1];stationaryProbability=A\b;
a=stationaryProbability(4)/r;
end

function [p,net,ue,ch]=fixture
p=defaultParams('smoke');p.activity.upperBound='markov_rates';
p.N_MC=3;p.BW=1;p.rateEfficiency=1;p.noise_dBm=30;
p.precoders={'MF','statistical'};p.compute.parallel=false;
p.compute.verbose=false;p.compute.precision='double';
p.fp.initialLoad=.2;p.fp.damping=.6;p.fp.tolerance=1e-10;
p.fp.maxIterations=400;p.traffic.rho_d=.005;p.traffic.meanFileBits=1;
p.out.customFcn=@(~,u,~)zeros(u.n,1);
p.metrics.sinrGridDB=linspace(-20,20,101);
net=struct('id',1,'nBS',1,'nAP',1,'txM',[1;1],...
    'txPower',[2;1],'isBS',[true;false],...
    'grid',struct('xy',[0 0;1 0],'area',[2;3],'bs',[1;1],'ap',[1;0]));
ue=struct('n',2,'xy',net.grid.xy,'bs',[1;1],'ap',[1;0],...
    'areaWeight',[2;3],'observe',true(2,1),'isPopulation',true(2,1),...
    'realization',1);
ch.H={repmat(reshape([sqrt(2) sqrt(3)],1,2,1),1,1,p.N_MC);...
    repmat(reshape([1 .5],1,2,1),1,1,p.N_MC)};
ch.Hhat=ch.H;ch.RhatGrid={ones(1,1,2);ones(1,1,2)};
end

function assertClose(a,b)
assert(isequal(size(a),size(b)));
assert(isequal(isinf(a),isinf(b)) && isequal(isnan(a),isnan(b)));
use=isfinite(a)&isfinite(b);
if any(use(:))
    assert(max(abs(double(a(use))-double(b(use))))<1e-9);
end
end
