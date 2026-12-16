function test_sessions()
%TEST_SESSIONS Check mapping, statistics, delay accounting and frame recovery.
    state = rng;
    cleanup = onCleanup(@() rng(state)); %#ok<NASGU>
    s = run_sessions(false);
    assert(isequal(rng,state));
    assert(max(abs(s.symbols.ber(:,1)-s.symbols.qpskTheory)) < .006);
    for b = [2 4]
        table = dec2bin(0:2^b-1,b)-'0';
        bits = reshape(table.',[],1);
        symbols = radio.mapping_QAM(bits,b);
        assert(numel(unique(symbols))==2^b);
        assert(isequal(bits, double(radio.demapping_QAM(symbols,b))));
    end
    for beta = [0 .25 .5 1]
        p = session2_pulses(beta);
        assert(all(isfinite([p.rrc;p.rc])));
        assert(abs(p.mainTap-1) < 1e-12);
    end
    w = session3_waveform(Inf);
    assert(w.ber==0 && w.evm<.01);
    assert(norm(w.filtered(w.indices)-w.samples) < 1e-9);
    assert(max(abs(s.fading.power-1)) < .02);
    assert(abs(s.fading.losPower-s.fading.kLinear/(1+s.fading.kLinear))<.015);
    q = session5_equalization(Inf,6);
    assert(all(q.meanBer==0));
    assert(s.capture.offsetSamples==37);
    ref = radio.frame();
    for lag = [0 1 159]
        received = [zeros(lag,1); (1-2i)*ref.tx];
        a = session6_synchronization(received.',ref);
        assert(a.offsetSamples==lag && all(a.ber==0));
    end
    try
        radio.syncfun(ref.tx(1:end-1),ref.tx);
        error('tests:ExpectedError','Incomplete reference accepted.');
    catch err
        assert(strcmp(err.identifier,'radio:Window'));
    end
    fprintf('All six wireless sessions passed.\n');
end
