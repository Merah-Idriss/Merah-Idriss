function tests_core
%TESTS_CORE Deterministic two-transmitter checks of the actual solver.
p=defaultParams('smoke'); p.activity.upperBound='one'; p.N_MC=3; p.BW=1; p.noise_dBm=30;
p.rateEfficiency=1; p.traffic.rho_d=0.05;
p.fp.damping=1; p.fp.tolerance=1e-9; p.fp.maxIterations=300;
p.out.customFcn=@(~,u,~)zeros(u.n,1);
p.metrics.sinrGridDB=linspace(-10,10,81);
net=struct('id',1,'nBS',1,'nAP',1,'txM',[1;1],...
    'txPower',[1;1],'isBS',[true;false],...
    'grid',struct('xy',[0 0],'area',1,'bs',1,'ap',1));
ue=struct('n',1,'xy',[0 0],'bs',1,'ap',1,'areaWeight',1,...
    'observe',true,'isPopulation',true,'realization',1);
ch.H={ones(1,1,3);ones(1,1,3)}; ch.Hhat=ch.H;
ch.RhatGrid={1;1};
cfg=makeConfigurations(p); assert(numel(cfg)==160);
sol=FixedPointIterations(net,ue,ch,p,cfg);
assert(all(sol.converged) && all(sol.feasible),'Stable synthetic queues did not converge.');
assert(all(sol.rawResidual<=p.fp.tolerance));
for k=1:numel(cfg)
    if sol.iterations(k)<size(sol.history,1)
        assert(all(isnan(sol.history(sol.iterations(k)+1:end,k))),...
            'A converged configuration continued to update.');
    end
end
% In one antenna both normalized precoders are the same.
for a=1:4
    mf=find([cfg.precoderIndex]==1 & [cfg.activityIndex]==a);
    st=find([cfg.precoderIndex]==2 & [cfg.activityIndex]==a);
    difference=sol.theta(:,mf)-sol.theta(:,st);
    assert(max(abs(difference(:)))<1e-8);
end
assert(all(sol.rates.tightLower(:)>=sol.rates.harmonicLower(:)-1e-8));
assert(all(sol.rates.tightLower(:)<=sol.rates.tightUpper(:)+1e-8));
lo=sol.rates.harmonicLower; hi=sol.rates.tightUpper; sumR=sol.rates.sumUpper;
assert(all(lo(:)<=hi(:)+1e-12) && all(hi(:)<=sumR(:)+1e-12));
for endpoint=[0 1]
    ids=find([cfg.omega]==endpoint);
    difference=lo(:,ids)-sumR(:,ids);
    assert(max(abs(difference(:)))<1e-12);
    difference=sol.theta(:,ids)-sol.theta(:,ids(1));
    assert(max(abs(difference(:)))<1e-8);
    if endpoint==1, assert(all(sol.theta(2,ids)==0)); end
end
% At fixed loads, increasing conditional interference decreases rate.
phy=preparePHY(net,ue,ch,p,cfg); gains=phy.MFgains{2};
sel=find([cfg.precoderIndex]==1 & [cfg.omegaIndex]==10);
theta=repmat([0.2;0.4],1,4);
C=evaluatePHY(gains,theta,cfg,sel,phy,ue,p);
assert(all(C(:,1)<=C(:,3)+1e-12));
assert(all(C(:,3)<=C(:,4)+1e-12));
assert(all(C(:,4)<=C(:,2)+1e-12));
% Clipping a saturated solution never makes its queue stable.
p.traffic.rho_d=5;
sat=FixedPointIterations(net,ue,ch,p,cfg);
assert(~any(sat.feasible));
F=empiricalCDF([0 1 1 4],[0 0.5 1 3 4]);
assert(max(abs(F-[.25 .25 .75 .75 1]'))<1e-12);
[q,bracket]=quantileFromCDF([0 1 2],[0 .4 1],.5);
assert(q==2 && isequal(bracket,[1 2]));
fprintf('tests_core passed (160 actual coupled fixed points, stability, bounds, endpoints).\n');
end
