function [segments, summary] = run_segments(cfg, keepResponses)
%RUN_SEGMENTS Refresh scattering geometry on quasi-stationary intervals.
%   SEGMENTS = RUN_SEGMENTS(CFG) returns one channel per interval. Its
%   times are global. Neighbours share an endpoint with distinct ray states.
%   [~, S] = RUN_SEGMENTS(CFG, false) keeps only the segment statistics.
%   S.covariance(:,:,k) averages H*H' over time and frequency (report, 5.9).
    if nargin < 1
        cfg = spatial_config('track');
    end
    if nargin < 2
        keepResponses = true;
    end
    validateattributes(keepResponses, {'logical'}, {'scalar'});
    validateattributes(cfg.trackM, {'double'}, {'scalar','finite','positive','real'});
    speed = norm(cfg.velocityMps);
    if speed == 0
        error('sc:Velocity', 'A segmented track requires motion.');
    end
    if ~isfield(cfg, 'segmentM') || isempty(cfg.segmentM)
        targetM = 0.5*sqrt(mean(cfg.correlationM.^2));
    else
        validateattributes(cfg.segmentM, {'double'}, {'scalar','finite','positive','real'});
        targetM = cfg.segmentM;
    end
    count = max(1, round(cfg.trackM/targetM));
    local = cfg;
    local.trackM = cfg.trackM/count;
    segments = {};
    if keepResponses
        segments = cell(1, count);
    end
    if nargout > 1
        nRx = prod(cfg.rxShape);
        summary.startM = (0:count-1)*local.trackM;
        summary.covariance = complex(zeros(nRx, nRx, count));
        summary.similarity = zeros(1, count);
        summary.meanDelaySpreadS = zeros(1, count);
        summary.meanKDb = zeros(1, count);
    end

    for index = 1:count
        startS = (index-1)*local.trackM/speed;
        local.rxM = cfg.rxM + cfg.velocityMps*startS;
        run = run_spatial_consistency(local, false);
        if nargout > 1
            % Each column is one transmit element at one tone and time.
            h = reshape(run.H, nRx, []);
            covariance = (h*h')/(numel(run.timeS)*cfg.toneCount);
            scale = norm(covariance, 'fro');
            if ~isfinite(scale) || scale == 0
                error('sc:Covariance', 'Cannot normalise a zero or nonfinite channel.');
            end
            unit = covariance/scale;
            if index == 1
                reference = unit;
            end
            % The real trace is nonnegative for Hermitian PSD matrices.
            similarity = real(sum(conj(reference(:)).*unit(:)));
            summary.similarity(index) = min(1, max(0, similarity));
            summary.covariance(:,:,index) = covariance;
            summary.meanDelaySpreadS(index) = mean(run.rmsDelayS);
            summary.meanKDb(index) = mean(10*log10(run.largeScale.kLinear));
            clear h
        end
        if keepResponses
            run.timeS = run.timeS + startS;
            run.midpointS = run.midpointS + startS;
            segments{index} = run;
        end
        clear run
    end
end
