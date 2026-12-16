function r = session6_synchronization(samples,frame)
%SESSION6_SYNCHRONIZATION Locate a complete frame in a block of IQ samples.
%   With no arguments, emulate a capture with 37 leading samples and a
%   partial repeat. For offline SDR input pass the matching radio.frame.
    if nargin == 0
        frame = radio.frame(10);
        frame.symbolRateHz = 2.5e6;
        burst = [zeros(37,1); frame.tx; frame.tx(1:600)];
        samples = radio.awgn(0.8*exp(0.7i)*burst,frame,24);
    elseif nargin ~= 2
        error('radio:Capture','Supply both the IQ samples and reference frame.');
    end
    [aligned,offset,score] = radio.syncfun(samples,frame.tx);
    r = radio.decode(aligned,frame);
    r.offsetSamples = offset;
    r.delaySeconds = offset/(frame.symbolRateHz*frame.sps);
    r.correlation = score;
    r.aligned = aligned;
end
