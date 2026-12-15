function c = ndi_config()
% NDI_CONFIG Illustrative parameters for a generated square network.
% Distances are in metres, powers in watts and traffic in bit/s.
c.seed = 91;
c.side = 900;
c.grid = 16;
c.rx = 2;
c.tx = 4;
c.layers = 2;
c.draws = 5;
c.bandwidth = 15e6;
c.noise = 8e-13;
c.transmit = 3;
c.power = 'equal';     % 'equal' or 'waterfill' (noise-only allocation)
c.threshold = 1;      % linear SINR threshold for at least one layer
c.peakDemand = 1.4e8;
c.periods = 5;
c.tolerance = 1e-7;
c.iterations = 150;
c.relaxation = .65;
c.retention = [.65 .82];
c.selectivity = 4;
c.trials = 5;
c.coverageFraction = .92;
c.edgeFraction = .75;
c.sleep = .12;
c.wake = .65;
c.activeW = 90;
c.slopeW = 130;
c.sleepW = 12;
c.wakeWh = 3;
c.periodHours = 1;
end
