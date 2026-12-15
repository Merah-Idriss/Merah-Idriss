function p = run_mobility(show)
% RUN_MOBILITY Straight path past a transmitter and two fixed scatterers.
if nargin==0, show=true; end
t = (0:.002:8)';
position = [12*(t-4) 15*ones(size(t)) 1.5*ones(size(t))];
p = track_paths(position,t,[0 0 20],[-25 40 7; 29 -15 5],3.5e9);
if show
    figure;
    subplot(3,1,1); plot(t,p.delay*1e9); ylabel('Delay (ns)'); grid on;
    legend('Direct','Reflection A','Reflection B');
    subplot(3,1,2); plot(t,p.azimuth*180/pi); ylabel('Azimuth (deg)'); grid on;
    subplot(3,1,3); plot(p.midpoint,p.doppler); ylabel('Doppler (Hz)');
    xlabel('Time (s)'); grid on;
end
end
