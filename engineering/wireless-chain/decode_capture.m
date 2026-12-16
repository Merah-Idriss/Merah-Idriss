function out = decode_capture(device,p,nFrames)
%DECODE_CAPTURE Recover complete reference frames from a configured B210.
%   Each accepted buffer must contain at least one full frame. Skip buffers
%   with overflow or too few valid samples. Release the radio on exit.
    validateattributes(nFrames,{'numeric'},{'scalar','integer','positive'});
    done = onCleanup(@() release(device)); %#ok<NASGU>
    out.offset = nan(nFrames,1);
    out.ber = nan(nFrames,2);
    for index = 1:nFrames
        [samples,count,overflow] = step(device);
        if overflow || count < numel(p.tx), continue; end
        answer = session6_synchronization(samples(1:count),p);
        out.offset(index) = answer.offsetSamples;
        out.ber(index,:) = answer.ber;
    end
    out.valid = isfinite(out.offset);
    if ~any(out.valid)
        error('radio:EmptyCapture','No complete, uninterrupted buffer was received.');
    end
    out.meanBer = mean(out.ber(out.valid,:),1);
end
