function test_chain()
%TEST_CHAIN Compare with explicit Session 1 labels and full FIR convolution.
    for b = [2 4]
        words = dec2bin(0:2^b-1,b)-'0';
        bits = reshape(words.',[],1);
        s = chain.mapping_QAM(bits,b,numel(bits));
        if b == 2
            expected = [-1-1i; -1+1i; 1-1i; 1+1i];
        else
            [q,i] = ndgrid([3 1 -3 -1],[-3 -1 3 1]);
            expected = i(:)+1i*q(:);
        end
        assert(isequal(s,expected));
        assert(abs(mean(abs(s).^2) - 2*(2^b-1)/3) < 1e-12);
        z = chain.symbol_estimation_QAM(s+0.45-0.65i,b);
        assert(isequal(bits, double(chain.demapping_QAM(z,b))));
    end
    for a = [0 0.25 0.5 1]
        for shape = {'normal','sqrt'}
            g = chain.raised_cosine(a,16,4,shape{1});
            assert(all(isfinite(g)) && abs(norm(g)-1)<1e-12);
            assert(norm(g-fliplr(g))<1e-12);
        end
    end
    g = chain.raised_cosine(0.5,16,2,'sqrt');
    s = randn(17,2,5)+1i*randn(17,2,5);
    w = chain.convolution_TX(s,g,2);
    z = chain.convolution_RX(w,g,2,17);
    assert(isequal(size(w),[65 2 5]));
    up = zeros(33,1); up(1:2:end) = s(:,2,4);
    ref = conv(up,g(:));
    assert(norm(w(:,2,4)-ref)<1e-12);
    ref = conv(ref,conj(flipud(g(:))));
    assert(norm(z(:,2,4)-ref(33:2:65))<1e-12);
    assert(norm(z(:)-s(:))/norm(s(:))<0.015);

    % The lab's old shared I/Q draw would fail the circularity test.
    h = chain.generate_channel(80000,'Rayleigh',0);
    assert(abs(mean(abs(h).^2)-1)<0.02 && abs(mean(h.^2))<0.02);
    K = 10^0.6;
    h = chain.generate_channel(80000,'Rice',K);
    assert(abs(mean(h)+sqrt(K/(K+1)))<0.015);
    assert(abs(abs(mean(h))^2/var(h)-K)<0.12);
    before = rng;
    a = chain.generate_channel(9,'Rice',0,2,2);
    rng(before);
    b = chain.generate_channel(9,'Rayleigh',0,2,2);
    assert(isequal(a,b));
    fprintf('PASS  Gray labels, RC/RRC filters, frame alignment and fading moments\n');
end
