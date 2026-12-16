function report = tests_channels()
%TESTS_CHANNELS Plain assertions; no MATLAB testing/statistics toolbox needed.
% Run from project root with: addpath('tests'); tests_channels
project = fileparts(fileparts(mfilename('fullpath')));
addpath(project);
originalRNG = rng;
restore = onCleanup(@() rng(originalRNG)); %#ok<NASGU>
[net,ue,p] = tinyInputs;
models = {'correlated','uncorrelated'};
methods = {'exact','sos'};
checks = 0;
for im = 1:numel(models)
    for is = 1:numel(methods)
        p.channel.model = models{im};
        p.channel.shadowMethod = methods{is};
        before = rng;
        base = ChannelGen(net,ue,p);
        assert(isequal(before,rng),'ChannelGen changed the caller RNG.');
        again = ChannelGen(net,ue,p);
        assert(isequal(base.H0,again.H0),'ChannelGen is not repeatable.');
        assert(isequal(base.E,again.E),'CSI-noise draws are not repeatable.');
        assert(isequal(base.R0,again.R0),'Covariance maps are not repeatable.');
        assert(strcmp(base.shadow.method,methods{is}));
        for t = 1:numel(net.isBS)
            m = net.txM(t);
            assert(isequal(size(base.H0{t}),[m ue.n p.N_MC]));
            assert(isequal(size(base.E{t}),[m ue.n p.N_MC]));
            for u = 1:ue.n
                r = double(base.R0{t}(:,:,u));
                assert(norm(r-r','fro')<1e-11,'Covariance is not Hermitian.');
                assert(abs(real(trace(r))-m)<1e-10,'trace(R0) must equal M.');
                assert(min(real(eig(r)))>-1e-10,'Covariance is not PSD.');
            end
            assert(isequal(base.R0{t}(:,:,1),base.gridR0{t}(:,:,1)), ...
                'Same UE/grid coordinate has different frozen statistics.');
            assert(isequal(base.R0{t}(:,:,3),base.gridR0{t}(:,:,2)));
        end
        p.channel.kappa = 0;
        before = rng;
        ch1 = shadowingRealization(net,ue,base,p,1);
        assert(isequal(before,rng),'Shadowing changed the caller RNG.');
        ch1again = shadowingRealization(net,ue,base,p,1);
        ch2 = shadowingRealization(net,ue,base,p,2);
        assert(isequal(ch1.shadowDB,ch1again.shadowDB));
        assert(isequal(ch1.H,ch1again.H));
        assert(norm(ch1.shadowDB-ch2.shadowDB,'fro')>0, ...
            'Different shadow realizations reused the same field.');
        assert(isequal(ch1.shadowDB(:,1),ch1.gridShadowDB(:,1)));
        assert(isequal(ch1.shadowDB(:,3),ch1.gridShadowDB(:,2)));
        for t = 1:numel(net.isBS)
            assert(isequal(ch1.Hhat{t},ch1.H{t}),'kappa=0 must give perfect CSI.');
            expected = bsxfun(@times,base.H0{t}, ...
                reshape(sqrt(ch1.lsf(t,:)),1,ue.n,1));
            assertRelative(ch1.H{t},expected,1e-12);
            ratio = reshape(sqrt(ch1.lsf(t,:)./ch2.lsf(t,:)),1,ue.n,1);
            assertRelative(ch1.H{t},bsxfun(@times,ch2.H{t},ratio),1e-12);
        end
        p.channel.kappa = 1;
        noCSI = shadowingRealization(net,ue,base,p,1);
        for t = 1:numel(net.isBS)
            assert(isequal(noCSI.Hhat{t},base.E{t}), ...
                'kappa=1 must leave only the stored CN(0,I) perturbation.');
            for g = 1:size(net.grid.xy,1)
                assert(isequal(noCSI.RhatGrid{t}(:,:,g),eye(net.txM(t))), ...
                    'kappa=1 estimate covariance must equal I.');
            end
        end
        p.channel.kappa = 0.3;
        imperfect = shadowingRealization(net,ue,base,p,1);
        for t = 1:numel(net.isBS)
            expected = sqrt(1-p.channel.kappa^2)*ch1.H{t}+p.channel.kappa*base.E{t};
            assertRelative(imperfect.Hhat{t},expected,1e-12);
            for g = 1:size(net.grid.xy,1)
                expected = (1-p.channel.kappa^2)*imperfect.gridLSF(t,g)* ...
                    base.gridR0{t}(:,:,g)+p.channel.kappa^2*eye(net.txM(t));
                assertRelative(imperfect.RhatGrid{t}(:,:,g),expected,1e-12);
            end
        end
        checks = checks+1;
    end
end

% Distributional check, independent of the matrix-construction assertions:
% realized channels must have the stored second moment and random LoS phase.
p.N_MC = 4096;
p.channel.sigmaSF = 0;
p.channel.KsigmaDB = 0;
for im = 1:numel(models)
    p.channel.model = models{im};
    b = ChannelGen(net,ue,p);
    for t = 1:numel(net.isBS)
        for u = 1:ue.n
            h = reshape(double(b.H0{t}(:,u,:)),net.txM(t),p.N_MC);
            empirical = (h*h')/p.N_MC;
            assertRelative(empirical,double(b.R0{t}(:,:,u)),0.15);
            assert(norm(mean(h,2))/sqrt(net.txM(t))<0.1, ...
                'Random LoS phase should produce approximately zero mean.');
        end
    end
end
% Per-type overrides are independent, including complete path-gain laws.
[net,ue,p]=tinyInputs;
p.bs.channel=struct('nu',2.8,'refLossDB',-35,'model','uncorrelated', ...
    'KmuDB',4,'KsigmaDB',0,'sigmaSF',0,'kappa',0);
p.ap.channel=struct('nu',4.5,'refLossDB',-55,'model','correlated', ...
    'KmuDB',12,'KsigmaDB',0,'sigmaSF',7,'kappa',1, ...
    'dCorr',120,'nShadowModes',32,'shadowMethod','sos');
b=ChannelGen(net,ue,p);
assert(strcmp(b.modelByTX{1},'uncorrelated')&&strcmp(b.modelByTX{2},'correlated'));
assert(all(abs(b.K(1,:)-10^(.4))<1e-12));
assert(all(abs(b.K(2,:)-10^(1.2))<1e-12));
for t=1:2
    if t==1, law=p.bs.channel; else, law=p.ap.channel; end
    d=sqrt(sum(bsxfun(@minus,ue.xy,net.txXY(t,:)).^2,2)+ ...
        (net.txHeight(t)-p.h_UT)^2);
    expected=10^(law.refLossDB/10)*max(d,1).^(-law.nu);
    assertRelative(b.pathGain(t,:),expected.',1e-12);
end
assert(strcmp(b.shadowBS.method,'none')&&strcmp(b.shadowAP.method,'sos'));
assert(b.shadowAP.dCorr==120 && b.shadowAP.nModes==32);
sh=shadowingRealization(net,ue,b,p,3);
assert(all(sh.shadowDB(1,:)==0)&&any(sh.shadowDB(2,:)~=0));
assert(isequal(sh.Hhat{1},sh.H{1})&&isequal(sh.Hhat{2},b.E{2}));
assert(isequal(sh.kappa,[0;1]));
p.bs.channel.pathGainFcn=@(d3,d2,fc,ht,hu)2e-7*exp(-d3/500)/(1+d2/100);
p.ap.channel.pathGainFcn=@(d3,d2,fc,ht,hu)(fc/3.5e9)*(ht-hu)^2*1e-9/max(1,d3)^2;
custom=ChannelGen(net,ue,p);
for t=1:2
    if t==1, callback=p.bs.channel.pathGainFcn; else, callback=p.ap.channel.pathGainFcn; end
    for u=1:ue.n
        d2=norm(net.txXY(t,:)-ue.xy(u,:)); d3=hypot(d2,net.txHeight(t)-p.h_UT);
        expected=callback(d3,d2,p.f_c,net.txHeight(t),p.h_UT);
        assertRelative(custom.pathGain(t,u),expected,1e-12);
    end
    for g=1:size(net.grid.xy,1)
        d2=norm(net.txXY(t,:)-net.grid.xy(g,:)); d3=hypot(d2,net.txHeight(t)-p.h_UT);
        expected=callback(d3,d2,p.f_c,net.txHeight(t),p.h_UT);
        assertRelative(custom.gridPathGain(t,g),expected,1e-12);
    end
end
report = struct('passed',true,'modelShadowCombinations',checks, ...
    'empiricalCovarianceDraws',4096,'perTypeOverrides',true);
fprintf('tests_channels: passed (%d model/shadow combinations).\n',checks);
end

function [net,ue,p] = tinyInputs
p = defaultParams('smoke');
p.bs.channel=struct; p.ap.channel=struct;
p.N_MC = 16;
p.compute.precision = 'double';
p.compute.channelBlockMC = 8;
p.bs.MH = 2; p.bs.MV = 2;
p.ap.MH = 1; p.ap.MV = 2;
p.channel.Lrays = 6;
p.channel.nShadowModes = 96;
p.channel.dCorr = 45;
p.channel.sigmaSF = 4;
p.channel.KmuDB = 9;
p.channel.KsigmaDB = 2;
net.id = 19;
net.txXY = [0 0;90 0];
net.txHeight = [50;10];
net.txPower = [p.bs.powerW;p.ap.powerW];
net.txM = [4;2];
net.isBS = [true;false];
net.nBS = 1; net.nAP = 1;
ue.xy = [30 0;50 20;75 -15];
ue.n = size(ue.xy,1);
ue.realization = 7;
ue.seed = 221;
net.grid.xy = [ue.xy(1,:);ue.xy(3,:);-20 35];
end

function assertRelative(actual,expected,tolerance)
relative = norm(double(actual(:))-double(expected(:)))/ ...
    max(norm(double(expected(:))),realmin);
assert(relative<tolerance,'Relative numerical error exceeds tolerance.');
end
