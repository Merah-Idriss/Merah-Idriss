function [bits,estimates,Hhat,Y] = receive(wave,P,H,N0,link,cfg,g,scale)
%RECEIVE Match-filter the noisy waveform and recover the original bit order.
%   True H is used only when the perfect-CSI benchmark is selected.
    R = chain.convolution_RX(wave,g,cfg.sps,cfg.pilots+cfg.slots);
    if strcmpi(cfg.csi,'ls')
        Hhat = mimo.estimate_channel(R(1:cfg.pilots,:,:),P);
    elseif strcmpi(cfg.csi,'perfect')
        Hhat = H;
    else
        error('mimo:CSI','Choose ls or perfect.');
    end
    Y = R(cfg.pilots+1:end,:,:);
    estimates = mimo.detect(Y,Hhat,N0,link.mode);
    bits = cell(size(estimates));
    for d = 1:numel(estimates)
        decisions = chain.symbol_estimation_QAM(scale*estimates{d},link.b);
        bits{d} = chain.demapping_QAM(decisions,link.b);
    end
end
