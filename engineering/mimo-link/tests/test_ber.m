function test_ber()
%TEST_BER Validate energy, noise and combining against coherent QPSK theory.
%   Test symbols pass through both FIR filters. Perfect CSI isolates the
%   physical chain from finite-pilot estimation error.
    cfg = mimo_config();
    cfg.slots = 32; cfg.csi = 'perfect';
    g = chain.raised_cosine(cfg.rolloff,cfg.span,cfg.sps,'sqrt');
    links = mimo.links();
    gamma = 10^(5/10);
    N0 = 1/gamma;
    theta = ((1:20000)-0.5)*(pi/2)/20000;
    cases = {'AWGN','Rayleigh SISO','Rayleigh Alamouti 2x1','Rayleigh Alamouti 2x2', ...
             'Rayleigh ZF 2x2'};
    for j=1:5
        link = links(max(1,j-1));
        link.b=2; link.bitsPerUse=2;
        if j==5, link.bitsPerUse=4; end
        if j==1
            theory = 0.5*erfc(sqrt(gamma/2));
        else
            % Craig's integral for independent Rayleigh branches.
            L = link.nt*link.nr;
            % After ZF the projected gain has Nr-Nt+1 diversity branches.
            if j==5, L = link.nr - link.nt + 1; end
            theory = 0.5*mean((1 + gamma./(2*link.nt*sin(theta).^2)).^(-L));
        end
        F = 250; B = 24;
        rates = zeros(F,B);
        for k = 1:B
            bits = rand(cfg.slots*link.bitsPerUse,F)>0.5;
            [x,P,~,scale] = mimo.transmit(bits,link,cfg,g);
            H = ones(1,1,F);
            if j>1, H = chain.generate_channel(F,'Rayleigh',0,link.nr,link.nt); end
            wave = mimo.propagate(x,H);
            wave = wave + sqrt(N0/2)*(randn(size(wave))+1i*randn(size(wave)));
            rx = mimo.receive(wave,P,H,N0,link,cfg,g,scale);
            rates(:,k) = mean(rx{1} ~= bits,1).';
        end
        observed = mean(rates(:));
        se = std(rates(:))/sqrt(numel(rates));
        fprintf('QPSK  %-22s  measured %.6f  theory %.6f  SE %.6f\n', ...
            cases{j},observed,theory,se);
        assert(abs(observed-theory)<5*se+1e-4);
    end
    % Ideal orthogonal training with independent complex noise has
    % per-entry LS mean-square error Nt*N0/L.
    P = [ones(10,1) (-1).^(0:9).']/sqrt(2);
    H = chain.generate_channel(10000,'Rayleigh',0,2,2);
    Yp = mimo.propagate(repmat(P,1,1,10000),H);
    Yp = Yp + sqrt(N0/2)*(randn(size(Yp))+1i*randn(size(Yp)));
    e = mimo.estimate_channel(Yp,P)-H;
    assert(abs(mean(abs(e(:)).^2)/(2*N0/10)-1)<0.03);
    fprintf('PASS  Independent BER references and pilot MSE\n');
end
