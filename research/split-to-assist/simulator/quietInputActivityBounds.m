function [a,info] = quietInputActivityBounds(links,C,p,columns)
%QUIETINPUTACTIVITYBOUNDS Quiet-input upper for exponential parent files.
%   [A,INFO] = QUIETINPUTACTIVITYBOUNDS(LINKS,C,P,COLUMNS) uses current
%   capacities to compute each transmitter's UNCAPPED offered load and the
%   same physical file fractions as the load integration. The bound is
%       1-(1-q)*max(1-bPartner/bOwn,0)/(1+LambdaPartner*bOwn/(1-r))^2.
%   LambdaPartner is a parent-request intensity [1/s], not a workload or
%   probability. It sums represented area ONCE per positive partner link.
%   bOwn and bPartner are mean normalized service requirements [s].
%   Common parent sizes remain shared across the subfiles. Only the parent
%   size distribution is exponential; no independent departure clocks are
%   assumed. At fixed positive rates, this is a bound for stable PS queues.
%
%   Zero-fraction own links and links without a potential partner return 0.
%   Unstable provisional states return 1 and INFO.stable=false. The solver
%   uses this helper jointly with the capacity/load/activity fixed point.
%   Physical endpoint coefficients are handled by evaluatePHY separately.

if nargin<4 || isempty(columns), columns=1:size(C,2); end
columns=reshape(columns,1,[]);
L=links.n; B=numel(columns); T=size(links.map,1);
assert(isequal(size(C),[L B]),'BSAP:QuietInputCapacity',...
    'Capacity columns must match the requested configurations.');
assert(all(columns>=1 & columns<=size(links.fraction,2) & columns==floor(columns)),...
    'BSAP:QuietInputColumns','Invalid configuration columns.');
validateattributes(C,{'numeric'},{'real','finite','nonnegative'});
assert(isfield(p.traffic,'fileDistribution') && ...
    strcmpi(p.traffic.fileDistribution,'exponential'),...
    'BSAP:QuietInputFileLaw',...
    'The quiet-input closed form requires traffic.fileDistribution=''exponential''.');
Fbar=p.traffic.meanFileBits;
validateattributes(Fbar,{'numeric'},{'real','finite','scalar','positive'});
validateattributes(p.traffic.rho_d,{'numeric'},...
    {'real','finite','scalar','nonnegative'});
fraction=double(links.fraction(:,columns));
positive=fraction>0;
assert(all(C(positive)>0),'BSAP:QuietInputCapacity',...
    'Positive-fraction streams need positive finite peak rates.');
work=zeros(L,B);
work(positive)=Fbar*fraction(positive)./double(C(positive));
lambda=(double(p.traffic.rho_d)/Fbar)*double(links.areaWeight(:));
loadTx=double(links.map*(lambda.*work));
arrivalTx=double(links.map*(lambda.*double(positive)));
ownLoad=loadTx(links.tx,:);
a=zeros(L,B); stable=true(L,B);
partnerLoad=zeros(L,B); partnerWork=zeros(L,B);
partnerArrivalRate=zeros(L,B);
paired=find(links.partner(:)>0);
if ~isempty(paired)
    U=max(links.ue);
    lookup=sparse(double(links.ue),double(links.tx),(1:L)',U,T);
    counterpart=full(lookup(double(links.ue(paired))+...
        (double(links.partner(paired))-1)*U));
    assert(all(counterpart>0),'BSAP:QuietInputPartner',...
        'Each potential partner must have a matching link for the same UE.');
    counterpart=counterpart(:);
    bp=work(counterpart,:); b=work(paired,:);
    q=loadTx(links.partner(paired),:); r=ownLoad(paired,:);
    rate=arrivalTx(links.partner(paired),:);
    cap=1;
    if isfield(p,'fp') && isfield(p.fp,'stabilityMargin')
        cap=1-double(p.fp.stabilityMargin);
    end
    use=positive(paired,:);
    stablePair=(r<cap) & (q<cap);
    local=zeros(numel(paired),B);
    local(use & ~stablePair)=1;
    good=use & stablePair;
    ratio=bp(good)./b(good);
    inverse=1./(1+rate(good).*b(good)./(1-r(good)));
    local(good)=1-(1-q(good)).*max(1-ratio,0).*inverse.^2;
    assert(all(isfinite(local(:))) && all(local(:)>=0 & local(:)<=1),...
        'BSAP:QuietInputActivity','The quiet-input formula produced an invalid activity.');
    a(paired,:)=local;
    stable(paired,:)=~use | stablePair;
    partnerLoad(paired,:)=q;
    partnerWork(paired,:)=bp;
    partnerArrivalRate(paired,:)=rate;
end
if nargout>1
    info=struct('stable',stable,'transmitterLoad',loadTx,...
        'transmitterArrivalRate',arrivalTx,'offeredOwnLoad',ownLoad,...
        'offeredPartnerLoad',partnerLoad,'meanOwnWork',work,...
        'meanPartnerWork',partnerWork,'partnerArrivalRate',partnerArrivalRate);
end
end
