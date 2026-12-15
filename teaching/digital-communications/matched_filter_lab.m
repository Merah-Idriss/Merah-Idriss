function out = matched_filter_lab(showPlot)
%MATCHED_FILTER_LAB Observe timing error after two root-raised-cosine filters.
%   The only deliberate impairment is a sampling offset. This makes the
%   effect of residual ISI visible separately from any channel noise.
    if nargin<1, showPlot=true; end
    base=fileparts(mfilename('fullpath'));
    originalPath=path; originalRng=rng;
    restore=onCleanup(@() reset_lab(originalPath,originalRng)); %#ok<NASGU>
    addpath(fullfile(base,'..','..','engineering','mimo-link'));
    rng(15,'twister');
    sps=8;
    bits=randi([0 1],2048,1);
    s=chain.mapping_QAM(bits,2);
    g=chain.raised_cosine(.35,12,sps,'sqrt');
    up=zeros(numel(s)*sps,1);
    up(1:sps:end)=s;
    y=conv(conv(up,g(:)),conj(flipud(g(:))));
    % The two FIR filters contribute a total delay of length(g)-1.
    idx=numel(g)+(0:numel(s)-1)'*sps;
    offsets=0:sps-1;
    samples=y(idx+offsets);
    errors=mean(abs(samples-s).^2,1)/mean(abs(s).^2);
    assert(errors(1)<errors(sps/2+1));
    assert(all(chain.demapping_QAM(samples(:,1),2)==bits));
    out=struct('delay',offsets/sps,'evm',sqrt(errors),'samples',samples);
    if showPlot
        figure('Color','w'); plot(out.delay,out.evm,'o-','LineWidth',1.8);
        xlabel('Timing offset / symbol period'); ylabel('RMS EVM'); grid on;
    end
end

function reset_lab(p,r)
    path(p); rng(r);
end
