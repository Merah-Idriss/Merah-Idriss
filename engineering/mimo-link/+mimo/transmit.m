function [wave,P,s,scale] = transmit(bits,link,cfg,g)
%TRANSMIT Use the lab mapper, append the coded payload to orthogonal pilots,
%   then pulse-shape each transmit antenna independently.
    if size(bits,1) ~= cfg.slots*link.bitsPerUse
        error('mimo:FrameLength','Check payload length and modulation.');
    end
    scale = sqrt(2*(2^link.b-1)/3);    % sqrt(2) or sqrt(10)
    s = chain.mapping_QAM(bits,link.b)/scale;
    payload = mimo.encode(s,link.mode);

    % The two pilot columns share QPSK phases and alternate relative sign.
    % P' * P = (L/Nt) I. For SISO only the first column is used.
    n = (0:cfg.pilots-1).';
    common = exp(1i*(pi/4 + (pi/2)*mod(n.^2+n+floor(n/3),4)));
    P = [common, common.*(-1).^n];
    P = P(:,1:link.nt)/sqrt(link.nt);
    frame = cat(1,repmat(P,1,1,size(bits,2)),payload);
    wave = chain.convolution_TX(frame,g,cfg.sps);
end
