function trace = inspect_frame(makePlot)
%INSPECT_FRAME Inspect a complete two-stream 16-QAM frame at 20 dB.
%   trace = inspect_frame(false) also works without graphics.
    if nargin < 1, makePlot = true; end
    cfg = mimo_config('lab');
    saved = rng;
    restore = onCleanup(@() rng(saved)); %#ok<NASGU>
    rng(cfg.seed,'twister');
    links = mimo.links(); link = links(5);
    g = chain.raised_cosine(cfg.rolloff,cfg.span,cfg.sps,'sqrt');
    bits = rand(cfg.slots*link.bitsPerUse,1) >= 0.5;
    [wave,P,s,scale] = mimo.transmit(bits,link,cfg,g);
    H = chain.generate_channel(1,'Rice',10^(cfg.KdB/10),2,2);
    N0 = 10^(-cfg.snrDb/10);
    clean = mimo.propagate(wave,H);
    noisy = clean + sqrt(N0/2)*(randn(size(clean))+1i*randn(size(clean)));
    [decoded,est,Hhat,Y] = mimo.receive(noisy,P,H,N0,link,cfg,g,scale);
    trace.config = cfg;
    trace.config.frames = 1;
    trace.config.channels = {'Rician'};
    trace.bits = bits; trace.pilots = P;
    trace.symbols = reshape(s,2,[]).';
    trace.pulse = g; trace.tx = wave; trace.rx = noisy;
    trace.H = H; trace.Hhat = Hhat; trace.samples = Y;
    trace.zf = reshape(est{1},2,[]).';
    trace.mmse = reshape(est{2},2,[]).';
    trace.decoded = decoded;
    trace.ber = [mean(bits~=decoded{1}),mean(bits~=decoded{2})];
    if ~makePlot, return; end

    figure('Color','w','Name','Single frame | 2x2 Rician channel', ...
        'NumberTitle','off','Position',[60 60 1050 655]);
    blue = [47 49 145]/255; green = [32 129 106]/255; orange = [229 102 18]/255;
    subplot(2,3,1:3);
    % Origin of time is the first pilot pulse center.
    n = (0:(cfg.span+cfg.pilots+16)*cfg.sps).';
    t = (n/cfg.sps - cfg.span/2)*1e9/cfg.symbolRate;
    plot(t,real(wave(n+1,1)),'-o','MarkerSize',3,'Color',blue); hold on;
    plot(t,real(wave(n+1,2)),'-s','MarkerSize',3,'Color',green);
    boundary = (cfg.pilots-0.5)*1e9/cfg.symbolRate;
    plot([boundary boundary],ylim,'--','Color',orange,'LineWidth',1.6);
    xlim([t(1),t(end)]);
    legend('TX 1','TX 2','Payload boundary','Location','northeast');
    title('Pulse-shaped transmit signals  |  10 pilot slots followed by 16-QAM data');
    xlabel('Time relative to the first pilot (ns)'); ylabel('In-phase amplitude'); grid on;

    ref = unique(trace.symbols(:));
    data = {Y(:,1),trace.zf(:,1),trace.mmse(:,1)};
    names = {'RX 1 before separation','ZF  |  stream 1','MMSE  |  stream 1'};
    lim = 1.05*max(abs([real(data{2});imag(data{2});real(data{3});imag(data{3})]));
    for j = 1:3
        subplot(2,3,3+j);
        plot(real(data{j}),imag(data{j}),'.','Color',blue,'MarkerSize',4);
        hold on;
        if j>1
            plot(real(ref),imag(ref),'o','Color',orange,'LineWidth',1.6,'MarkerSize',7);
            axis([-lim lim -lim lim]);
        end
        axis square; grid on;
        xlabel('In-phase'); ylabel('Quadrature'); title(names{j});
    end
end
