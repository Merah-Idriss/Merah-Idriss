function r = session1_symbols(snrDb, n)
%SESSION1_SYMBOLS Compare Gray-coded QPSK and 16-QAM at fixed Es/N0.
    if nargin < 1, snrDb = 0:2:16; end
    if nargin < 2, n = 50000; end
    r.snrDb = snrDb(:);
    r.bitsPerSymbol = [2 4];
    r.ber = zeros(numel(snrDb),2);
    r.qpskTheory = 0.5 * erfc(sqrt(10.^(r.snrDb/10)/2));
    for col = 1:2
        b = r.bitsPerSymbol(col);
        bits = randi([0 1],n*b,1);
        s = radio.mapping_QAM(bits,b);
        Es = 2*(2^b-1)/3;
        z = (randn(n,1)+1i*randn(n,1))/sqrt(2);
        for k = 1:numel(snrDb)
            y = s + sqrt(Es/10^(snrDb(k)/10))*z;
            decided = radio.symbol_estimation_QAM(y,b);
            r.ber(k,col) = mean(radio.demapping_QAM(decided,b) ~= bits);
        end
    end
end
