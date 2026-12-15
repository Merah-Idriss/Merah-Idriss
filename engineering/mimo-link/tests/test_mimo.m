function test_mimo()
%TEST_MIMO Test the two antenna mappings, finite noise, pilots and block reuse.
    cfg = mimo_config();
    g = chain.raised_cosine(cfg.rolloff,cfg.span,cfg.sps,'sqrt');
    s = [1+2i; -2+4i];
    X = mimo.encode(s,'alamouti');
    assert(norm(X - [s(1) s(2);-conj(s(2)) conj(s(1))]/sqrt(2))<1e-13);
    assert(norm(X'*X - norm(s)^2/2*eye(2))<1e-12);
    H = [0.8-0.2i -0.3+0.8i; 0.3+0.1i 0.9-0.4i];
    links = mimo.links();
    for F = [1 11]
        for link = links
            h = repmat(H(1:link.nr,1:link.nt),1,1,F);
            bits = rand(cfg.slots*link.bitsPerUse,F)>0.5;
            [w,P,~,scale] = mimo.transmit(bits,link,cfg,g);
            assert(norm(P'*P - cfg.pilots/link.nt*eye(link.nt))<1e-12);
            pilots = mimo.propagate(repmat(P,1,1,F),h);
            est = mimo.estimate_channel(pilots,P);
            assert(norm(est(:)-h(:))<1e-12);
            clean = mimo.propagate(w,h);
            assert(norm(clean(:,:,1)-w(:,:,1)*h(:,:,1).','fro')<1e-12);
            [r,~,hhat] = mimo.receive(clean,P,h,0,link,cfg,g,scale);
            assert(norm(hhat(:)-h(:))/norm(h(:)) < 0.015);
            for j=1:numel(r), assert(isequal(r{j},bits)); end
        end
    end
    % Verify the gain-corrected MMSE output independently via an augmented fit.
    Y = randn(17,2)+1i*randn(17,2); N0 = 0.17;
    z = mimo.detect(Y,H,N0,'sm');
    A = H/sqrt(2);
    zf = A \ Y.';
    W = [A;sqrt(N0)*eye(2)] \ [eye(2);zeros(2)];
    mmse = (W*Y.')./diag(W*A);
    assert(norm(z{1}-zf(:))<1e-11 && norm(z{2}-mmse(:))<1e-11);
    z = mimo.detect(Y,ones(2),N0,'sm');
    assert(all(isfinite([z{1};z{2}])));

    cfg.frames=13; cfg.batch=5; cfg.slots=8; cfg.snrDb=[2 12]; cfg.verbose=false;
    state = rng;
    a = run_study(cfg);
    assert(isequal(state,rng));
    b = run_study(cfg);
    assert(isequal(a.bitErrors,b.bitErrors));
    assert(all(a.totalBits==cfg.frames*cfg.slots*[4 4 4 4 4 8 8]));
    assert(all(a.ber(:)>=0 & a.ber(:)<=1 & a.berSE(:)>=0));
    cfg.csi='perfect';
    c = run_study(cfg);
    assert(all(c.channelMSE(:)==0));
    cfg.pilots=3;
    caught=false;
    try
        run_study(cfg);
    catch e
        caught=strcmp(e.identifier,'mimo:Config');
    end
    assert(caught);
    fprintf('PASS  Coding, pilots, noiseless bit recovery, ZF, MMSE and reproducibility\n');
end
