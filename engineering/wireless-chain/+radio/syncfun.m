function [aligned,offset,score] = syncfun(samples,reference)
%SYNCFUN Maximise absolute correlation over complete, nonnegative lags.
%   Offset counts samples before the frame. Input orientation is immaterial.
    validateattributes(samples,{'double','single'},{'vector','finite','nonempty'});
    validateattributes(reference,{'double','single'},{'vector','finite','nonempty'});
    y = samples(:); x = reference(:);
    if numel(y) < numel(x) || ~any(x)
        error('radio:Window','A nonzero complete reference must fit in the capture.');
    end
    score = abs(conv(y,conj(flipud(x)),'valid'));
    [~,start] = max(score);
    offset = start-1;
    aligned = y(start:offset+numel(x));
end
