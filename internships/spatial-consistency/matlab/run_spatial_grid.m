function out = run_spatial_grid(rxM, cfg)
%RUN_SPATIAL_GRID Evaluate initial MIMO channels at fixed user positions.
%   RXM is 3-by-U. The seed fixes the same sinusoid banks, ray coupling
%   and initial phases for every user. Only the location changes.
%   Default: five points, 18 MHz at 3 GHz with 30 kHz tone spacing.
    if nargin < 1
        rxM = [84:3:96; 180*ones(1,5); 1.7*ones(1,5)];
    end
    if nargin < 2
        cfg = spatial_config();
        cfg.carrierHz = 3e9;
        cfg.bandwidthHz = 18e6;
        cfg.toneCount = 600;
        cfg.rxShape = [2 2];
        cfg.rollRad = 20*pi/180;
    end
    validateattributes(rxM, {'double'}, {'real','finite','nonempty','2d','nrows',3});
    cfg.trackM = 0;
    users = size(rxM,2);
    out.rxM = rxM;
    out.H = complex(zeros(prod(cfg.rxShape), prod(cfg.txShape), cfg.toneCount, users));
    for user = 1:users
        cfg.rxM = rxM(:,user);
        sample = run_spatial_consistency(cfg, false);
        out.H(:,:,:,user) = sample.H;
    end
    out.frequencyOffsetHz = sample.frequencyOffsetHz;
    % Normalised inner product of channel vectors against the first user.
    channels = reshape(out.H, [], users);
    normalised = channels ./ max(vecnorm(channels, 2, 1), realmin);
    out.similarity = abs(normalised(:,1)' * normalised);
end
