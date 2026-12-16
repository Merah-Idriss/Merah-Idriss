function y = awgn(x,p,snrDb)
%AWGN Set noise from transmitted sample power, including the pulse tails.
%   Holding this reference fixed preserves deep fades in the received SNR.
    if isinf(snrDb) && snrDb > 0, y = x; return; end
    power = p.sps * mean(abs(p.tx).^2);
    sigma = sqrt(power/(2*10^(snrDb/10)));
    y = x + sigma*(randn(size(x))+1i*randn(size(x)));
end
