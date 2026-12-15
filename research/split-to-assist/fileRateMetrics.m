function rates = fileRateMetrics(links,R,U,C)
%FILERATEMETRICS File-rate bounds and a weighted link-rate diagnostic.
% Optional C contains the scheduled peak rates at the SAME equilibrium as R.
% It enables tightLower, using parallel service plus the sum of PS excess
% delays. This bound requires a common parent size and fixed peak rates, but
% no independence between subfile delays. Without C only legacy metrics are
% returned; the new bound cannot be recovered from effective rates alone.
fraction=links.fraction;
work=zeros(size(R)); positive=fraction>0;
work(positive)=fraction(positive)./R(positive);
totalWork=links.toUE*work;
rates.harmonicLower=1./totalWork;
% A zero-fraction stream is absent, including if its unused capacity was Inf.
activeRate=R; activeRate(~positive)=0;
rates.sumUpper=links.toUE*activeRate;
rates.weightedDiagnostic=links.toUE*(fraction.*activeRate);
% Generic UE/configuration reduction supports arbitrary link ordering and any
% number of positive links per UE without a per-link MATLAB loop.
ratio=inf(size(R)); ratio(positive)=R(positive)./fraction(positive);
K=size(R,2); group=links.ue(:)+(0:K-1)*U;
rates.tightUpper=reshape(accumarray(group(:),double(ratio(:)),...
    [U*K 1],@min,Inf),U,K);
% Optimized accumarray(@min) can use NaN for empty groups with an Inf fill
% value. Explicitly restore the no-link convention without a group loop.
present=false(U,1); present(links.ue)=true;
rates.tightUpper(~present,:)=Inf;
if nargin>=4
    assert(isequal(size(C),size(R)),'BSAP:FilePeakRates',...
        'Peak rates and effective link rates must have the same dimensions.');
    c=double(C(positive)); v=double(R(positive));
    assert(all(isfinite(c) & c>0) && all(isfinite(v) & v>=0),...
        'BSAP:FilePeakRates','Positive-fraction links need finite positive C and nonnegative R.');
    assert(all(v<=c+64*eps.*max(1,c)),'BSAP:FilePeakRates',...
        'Effective link rates cannot exceed their peak rates.');
    service=zeros(size(R)); excess=zeros(size(R));
    service(positive)=fraction(positive)./c;
    % Equivalent to omega/R-omega/C, without cancellation near zero load.
    excess(positive)=work(positive).*max(0,1-v./c);
    parallel=reshape(accumarray(group(:),double(service(:)),...
        [U*K 1],@max,0),U,K);
    rates.tightLower=1./(parallel+links.toUE*excess);
end
end
