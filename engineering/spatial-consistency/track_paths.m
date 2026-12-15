function paths = track_paths(position,time,tx,reflectors,carrier)
% TRACK_PATHS Track direct and single-bounce paths in a dynamic 3D channel.
% All positions use metres. Each row of position is a time sample.
time = time(:);
assert(size(position,1)==numel(time) && size(position,2)==3);
assert(numel(time)>1 && all(diff(time)>0) && carrier>0);
c = 299792458;
last = [tx;reflectors];              % last interaction before the receiver
fixed = sqrt(sum((last-tx).^2,2));
for j = 1:size(last,1)
    v = last(j,:)-position;
    range = sqrt(sum(v.^2,2));
    assert(all(range>0),'Arrival direction is undefined at a source.');
    paths.delay(:,j) = (fixed(j)+range)/c;
    paths.azimuth(:,j) = unwrap(atan2(v(:,2),v(:,1)));
    paths.elevation(:,j) = atan2(v(:,3),hypot(v(:,1),v(:,2)));
end
% Refer each path to its initial phase. Differencing unwrapped delay
% avoids frequency aliasing from taking the argument of a complex phasor.
paths.phase = -2*pi*carrier*(paths.delay-paths.delay(1,:));
paths.phasor = exp(1i*paths.phase);
paths.doppler = diff(paths.phase,1,1)./(2*pi*diff(time));
paths.time = time;
paths.midpoint = (time(1:end-1)+time(2:end))/2;
end
