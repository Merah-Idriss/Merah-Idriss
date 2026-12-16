function [a,info] = workloadActivityBounds(links,C,p,columns)
%WORKLOADACTIVITYBOUNDS Shared-workload upper bound at fixed peak rates.
%   [A,INFO] = WORKLOADACTIVITYBOUNDS(LINKS,C,P,COLUMNS) evaluates the
%   per-link conditional-activity upper bound for the configurations in
%   COLUMNS. C is LINKS.n-by-numel(COLUMNS); LINKS.fraction retains all
%   configuration columns. If omitted, COLUMNS is 1:size(C,2).
%
%   For a serving queue of load r and partner load q=q0+qc, the bound is
%       min(1,q0+bPartner/bOwn+qc/(1-r)+deltaWorkload/bOwn).
%   qc contains ALL parent-request classes feeding this transmitter pair.
%   q0 is the remaining independent input to the partner. deltaWorkload is
%   the stationary mean workload increase due to those shared streams.
%   The rates are frozen during this queue argument. No exponential-file or
%   independent-departure assumption is made; the file second moment must
%   be supplied explicitly in P.traffic.fileSecondMomentBits2.
%
%   Zero-fraction serving rows and rows without a partner return A=0 because
%   no co-serving coefficient is needed there. Positive serving rows whose
%   partner has zero work return the independent background load q0.
%   Unstable provisional states return the conservative value 1 and have
%   INFO.stable=false. Such states are never certified stable by this helper.

if nargin<4 || isempty(columns), columns=1:size(C,2); end
columns=reshape(columns,1,[]);
L=links.n; B=numel(columns); T=size(links.map,1);
assert(isequal(size(C),[L B]),'BSAP:WorkloadCapacity', ...
    'Capacity columns must match the requested configurations.');
assert(all(columns>=1 & columns<=size(links.fraction,2) & columns==floor(columns)), ...
    'BSAP:WorkloadColumns','Invalid configuration columns.');
validateattributes(C,{'numeric'},{'real','finite','nonnegative'});
Fbar=p.traffic.meanFileBits;
validateattributes(Fbar,{'numeric'},{'real','finite','scalar','positive'});
assert(isfield(p.traffic,'fileSecondMomentBits2') && ...
    ~isempty(p.traffic.fileSecondMomentBits2),'BSAP:FileSecondMoment', ...
    'Set traffic.fileSecondMomentBits2 before using the workload upper bound.');
F2=p.traffic.fileSecondMomentBits2;
validateattributes(F2,{'numeric'},{'real','finite','scalar','nonnegative'});
assert(F2>=Fbar^2*(1-32*eps),'BSAP:FileSecondMoment', ...
    'The file second moment must be at least meanFileBits squared.');
F2=max(F2,Fbar^2); % Preserve the moment inequality under scalar roundoff.
validateattributes(p.traffic.rho_d,{'numeric'},{'real','finite','scalar','nonnegative'});

fraction=double(links.fraction(:,columns));
positive=fraction>0;
assert(all(C(positive)>0),'BSAP:WorkloadCapacity', ...
    'Positive-fraction streams need positive finite peak rates.');
work=zeros(L,B);
work(positive)=Fbar*fraction(positive)./double(C(positive));
lambda=(double(p.traffic.rho_d)/Fbar)*double(links.areaWeight(:));
incoming=lambda.*work;
incomingSecond=lambda.*(work.^2)*(F2/Fbar^2);
loadTx=double(links.map*incoming);
secondTx=double(links.map*incomingSecond);
ownLoad=loadTx(links.tx,:);

a=zeros(L,B);
partnerLoad=zeros(L,B); background=zeros(L,B); shared=zeros(L,B);
partnerWork=zeros(L,B); deltaWorkload=zeros(L,B);
stable=true(L,B);
hasPartner=find(links.partner(:)>0);
if ~isempty(hasPartner)
    U=max(links.ue);
    lookup=sparse(double(links.ue),double(links.tx),(1:L)',U,T);
    counterpartIndex=double(links.ue(hasPartner))+ ...
        (double(links.partner(hasPartner))-1)*U;
    counterpart=full(lookup(counterpartIndex));
    assert(all(counterpart>0),'BSAP:WorkloadPartner', ...
        'Each potential partner must have a matching link for the same UE.');
    counterpart=counterpart(:);
    otherWork=work(counterpart,:);
    bothPositive=positive(hasPartner,:) & positive(counterpart,:);

    % An ordered pair identifies the serving TX and its interfering partner.
    % Sparse reductions sum the PARTNER work over all shared UE classes.
    pairKey=double(links.tx(hasPartner))+ ...
        (double(links.partner(hasPartner))-1)*T;
    [~,~,pair]=unique(pairKey);
    group=sparse(pair,(1:numel(hasPartner))',1,max(pair),numel(hasPartner));
    qPair=group*(incoming(counterpart,:).*bothPositive);
    vPair=group*(incomingSecond(counterpart,:).*bothPositive);
    qc=full(qPair(pair,:)); vc=full(vPair(pair,:));
    q=loadTx(links.partner(hasPartner),:);
    v=secondTx(links.partner(hasPartner),:);
    q0=q-qc; v0=v-vc;
    % These are subset sums. Clamp only subtraction roundoff, rather than
    % silently projecting an inconsistent shared-load construction.
    toleranceQ=128*eps*max(1,max(q(:)));
    toleranceV=128*eps*max(1,max(v(:)));
    assert(all(q0(:)>=-toleranceQ) && all(v0(:)>=-toleranceV), ...
        'BSAP:WorkloadPartition','Shared input exceeds the partner input.');
    q0=max(q0,0); v0=max(v0,0);
    r=ownLoad(hasPartner,:);
    cap=1;
    if isfield(p,'fp') && isfield(p.fp,'stabilityMargin')
        cap=1-double(p.fp.stabilityMargin);
    end
    use=positive(hasPartner,:);
    stablePair=(r<cap) & (q<cap) & (q0<cap);
    local=zeros(numel(hasPartner),B);
    local(use & ~stablePair)=1;
    good=use & stablePair;
    change=zeros(size(q));
    % Algebraically equal to v/(2*(1-q))-v0/(2*(1-q0)), but avoids
    % cancellation when the shared workload becomes small near an endpoint.
    change(good)=vc(good)./(2*(1-q(good)))+ ...
        v0(good).*qc(good)./(2*(1-q(good)).*(1-q0(good)));
    ownWork=work(hasPartner,:);
    bound=zeros(size(q));
    bound(good)=q0(good)+otherWork(good)./ownWork(good)+ ...
        qc(good)./(1-r(good))+change(good)./ownWork(good);
    local(good)=min(1,bound(good));
    a(hasPartner,:)=local;
    partnerLoad(hasPartner,:)=q;
    background(hasPartner,:)=q0;
    shared(hasPartner,:)=qc;
    partnerWork(hasPartner,:)=otherWork;
    deltaWorkload(hasPartner,:)=change;
    stable(hasPartner,:)=~use | stablePair;
end

if nargout>1
    info=struct('stable',stable,'transmitterLoad',loadTx, ...
        'offeredOwnLoad',ownLoad,'offeredPartnerLoad',partnerLoad, ...
        'backgroundLoad',background,'sharedLoad',shared, ...
        'meanOwnWork',work,'meanPartnerWork',partnerWork, ...
        'workloadDifference',deltaWorkload);
end
end
