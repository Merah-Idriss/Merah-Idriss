function [device,tx] = configure_b210(role,serial,frequencyHz,gainDb,p)
%CONFIGURE_B210 Adapt the lab's SDR setup for an externally clocked B210.
%   This optional MATLAB helper constructs a single radio object. It does
%   not stream samples. Use one device per host or MATLAB process, and the
%   same saved frame p at each end. Release the object after acquisition.
%   Requires Communications Toolbox and its USRP radio support package.
    role = validatestring(role,{'transmit','receive'});
    validateattributes(frequencyHz,{'numeric'},{'real','scalar','positive','finite'});
    validateattributes(gainDb,{'numeric'},{'real','scalar','finite'});
    fs = p.sps*p.symbolRateHz;
    if fs < 5e6 || fs > 56e6
        error('radio:Clock','Choose an SDR sample rate between 5 and 56 MS/s.');
    end
    tx = 0.8*p.tx(:)/max(abs(p.tx));
    opts = {'Platform','B210','SerialNum',char(serial), ...
        'CenterFrequency',frequencyHz,'ChannelMapping',1, ...
        'LocalOscillatorOffset',20e3,'Gain',gainDb, ...
        'PPSSource','External','ClockSource','External', ...
        'MasterClockRate',fs,'TransportDataType','int16', ...
        'EnableBurstMode',false};
    if strcmp(role,'transmit')
        device = comm.SDRuTransmitter(opts{:},'InterpolationFactor',1);
    else
        device = comm.SDRuReceiver(opts{:},'DecimationFactor',1, ...
            'SamplesPerFrame',2*numel(tx),'OutputDataType','double');
    end
end
