function out = run_study(cfg)
%RUN_STUDY Simulate complete, independently faded waveform frames.
%   out = run_study(mimo_config('quick'));
%   Array indices are (SNR point, receiver, channel). A frame is the
%   independent sampling unit for the standard error of the BER.
    if nargin == 0, cfg = mimo_config(); end
    validate_config(cfg);
    previous = rng;
    restore = onCleanup(@() rng(previous)); %#ok<NASGU>
    rng(cfg.seed,'twister');
    g = chain.raised_cosine(cfg.rolloff,cfg.span,cfg.sps,'sqrt');
    links = mimo.links();
    out.config = cfg;
    out.labels = [links.labels];
    out.bitsPerUse = [];
    for link = links
        out.bitsPerUse = [out.bitsPerUse repmat(link.bitsPerUse,1,numel(link.labels))]; %#ok<AGROW>
    end
    out.netBitsPerUse = out.bitsPerUse * cfg.slots/(cfg.slots + cfg.pilots);
    out.frameBits = out.bitsPerUse * cfg.slots;
    dims = [numel(cfg.snrDb),numel(out.labels),numel(cfg.channels)];
    errors = zeros(dims);
    squared = zeros(dims);
    failed = zeros(dims);
    mse = zeros(dims);
    samples = (cfg.slots + cfg.pilots - 1)*cfg.sps + numel(g);
    for c = 1:numel(cfg.channels)
        if cfg.verbose
            fprintf('%s | %s CSI | %d frames | %d SNR points\n', ...
                    cfg.channels{c},upper(cfg.csi),cfg.frames,numel(cfg.snrDb));
        end
        for first = 1:cfg.batch:cfg.frames
            F = min(cfg.batch,cfg.frames-first+1);
            % Pair comparisons on the same bits, fading and standard noise.
            allBits = rand(max(out.frameBits),F) >= 0.5;
            allH = chain.generate_channel(F,cfg.channels{c},10^(cfg.KdB/10),2,2);
            W = (randn(samples,2,F)+1i*randn(samples,2,F))/sqrt(2);
            offset = 0;
            for link = links
                H = allH(1:link.nr,1:link.nt,:);
                bits = allBits(1:cfg.slots*link.bitsPerUse,:);
                [wave,P,~,scale] = mimo.transmit(bits,link,cfg,g);
                clean = mimo.propagate(wave,H);
                for i = 1:numel(cfg.snrDb)
                    % Unit-energy pulses preserve the per-sample noise variance.
                    N0 = 10^(-cfg.snrDb(i)/10);
                    noisy = clean + sqrt(N0)*W(:,1:link.nr,:);
                    [rx,~,Hhat] = mimo.receive(noisy,P,H,N0,link,cfg,g,scale);
                    hErr = sum(abs(Hhat(:)-H(:)).^2)/(link.nr*link.nt);
                    for d = 1:numel(rx)
                        j = offset+d;
                        ne = sum(rx{d} ~= bits,1);
                        errors(i,j,c) = errors(i,j,c) + sum(ne);
                        squared(i,j,c) = squared(i,j,c) + sum(ne.^2);
                        failed(i,j,c) = failed(i,j,c) + nnz(ne);
                        mse(i,j,c) = mse(i,j,c) + hErr;
                    end
                end
                offset = offset + numel(link.labels);
            end
            if cfg.verbose && (mod(first+F-1,1000)==0 || first+F-1==cfg.frames)
                fprintf('  %d / %d frames processed\n',first+F-1,cfg.frames);
            end
        end
    end
    out.bitErrors = errors;
    out.totalBits = cfg.frames*out.frameBits;
    out.ber = errors ./ out.totalBits;
    out.fer = failed/cfg.frames;
    out.channelMSE = mse/cfg.frames;
    if cfg.frames > 1
        scatter = max(0,squared - errors.^2/cfg.frames);
        out.berSE = sqrt(scatter / (cfg.frames*(cfg.frames-1))) ./ out.frameBits;
    else
        out.berSE = nan(dims);
    end
end

function validate_config(cfg)
    for name = {'slots','frames','batch','pilots','span','sps'}
        validateattributes(cfg.(name{1}),{'numeric'}, ...
            {'real','integer','positive','finite','scalar'},'run_study',name{1});
    end
    if mod(cfg.slots,2) || mod(cfg.pilots,2) || cfg.sps < 2
        error('mimo:Config','Use even payload and pilot lengths, and sps >= 2.');
    end
    validateattributes(cfg.snrDb,{'numeric'},{'real','finite','vector','nonempty'});
    validateattributes(cfg.KdB,{'numeric'},{'real','finite','scalar'});
    if ~iscellstr(cfg.channels) || isempty(cfg.channels) || ...
            ~all(cellfun(@(v) any(strcmpi(v,{'Rayleigh','Rice','Rician'})),cfg.channels))
        error('mimo:Config','Use a cell array of Rayleigh and/or Rician channel names.');
    end
end
