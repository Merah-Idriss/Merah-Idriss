function out=aloha_lab(showPlot)
%ALOHA_LAB Link feasibility, airtime and ALOHA in one synthetic cell.
%   Group devices by minimum feasible spreading factor, then vary population.
%   Sensitivities are illustrative. No acknowledgements, duty-cycle policing,
%   capture, cross-SF leakage or retransmissions are included.
    if nargin<1, showPlot=true; end
    sf=(7:12)';
    bw=125e3; payload=16; period=120; channels=3;
    sensitivity=[-123;-126;-129;-132;-134;-137]; % dBm
    % Explicit header, CRC, coding rate 4/5 and eight preamble symbols.
    ts=2.^sf/bw;
    de=double(ts>=.016);
    symbols=8+5*max(0,ceil((8*payload-4*sf+28+16)./(4*(sf-2*de))));
    airtime=ts.*(8+4.25+symbols);
    % Radial quantiles give equal probability mass per sample in a disk.
    distance=9000*sqrt(((1:5000)-.5)/5000);
    rx=14-39-29*log10(distance); % toy log-distance link budget in dBm
    [covered,group]=max(rx>=sensitivity,[],1);
    share=accumarray(group(covered>0)',1,[6 1])/numel(distance);
    nodes=0:100:10000;
    offered=(share.*airtime)*nodes/(period*channels);
    success=exp(-2*offered); % unslotted ALOHA, Poisson starts
    delivered=share'*success;
    assert(abs(delivered(1)-mean(covered))<1e-10 && all(diff(delivered)<=0));
    out=struct('nodes',nodes,'airtime',airtime,'share',share,'delivery',delivered);
    if showPlot
        figure('Color','w'); plot(nodes,delivered,'LineWidth',2);
        xlabel('Sensors'); ylabel('Probability of delivery per attempt');
        ylim([0 1]); grid on;
    end
end
