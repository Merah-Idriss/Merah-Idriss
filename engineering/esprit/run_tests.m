function run_tests()
%RUN_TESTS Run deterministic checks without opening figures or using toolboxes.
    state = rng;
    restoreState = onCleanup(@() rng(state)); %#ok<NASGU>
    rng(19, 'twister');
    tests = {@testSteering, @testPropagation, @testConstellation, ...
             @testPulseTiming, @testExactRecovery, @testWaveform, ...
             @testNoise, @testSector, @testParameterChecks, ...
             @testStatistics, @testRepeatability, @testExport};
    for k = 1:numel(tests)
        tests{k}();
        fprintf('  PASS  %s\n', func2str(tests{k}));
    end
    fprintf('All %d ESPRIT checks passed.\n', numel(tests));
end

function testSteering()
    % Half-wavelength spacing and a 30-degree arrival give a -pi/2 step.
    a = aVec(30, 4, 0.5);
    assert(isequal(size(a), [1, 4]));
    assert(norm(a - [1, -1i, -1, 1i]) < 1e-12);
    assert(norm(aVec(-30, 4, 0.5) - conj(a)) < 1e-12);
    assert(isequal(aVec(0, 3, 0.47), ones(1, 3)));
end

function testPropagation()
    angles = [25, -49];
    S = [1+1i, 1, 3i; 2, -2i, -1];
    X = propagation(S, angles, 5, 0.41);
    expected = zeros(5, 3);
    for m = 1:5
        for j = 1:2
            phase = 2*pi*0.41*(m-1)*sind(angles(j));
            expected(m,:) = expected(m,:) + exp(-1i*phase)*S(j,:);
        end
    end
    assert(norm(X - expected, 'fro') < 1e-12);

    % Mixing at a common carrier and then downconverting gives the same X.
    carrier = exp(1i*2*pi*(0:2)/6);
    passband = propagation(S .* carrier, angles, 5, 0.41);
    assert(norm(passband .* conj(carrier) - X, 'fro') < 1e-12);
end

function testConstellation()
    bits = (dec2bin(0:15, 4) - '0').';
    symbols = esprit.chain.mapping_QAM(bits, 4);
    assert(numel(unique(symbols)) == 16);
    assert(symbols(1) == -3+3i && abs(mean(abs(symbols).^2) - 10) < 1e-12);
    qpsk = esprit.chain.mapping_QAM(bits(1:2,1:4:end), 2);
    assert(numel(unique(qpsk)) == 4);
end

function testPulseTiming()
    model = esprit.prepare(esprit.config());
    g = model.pulse;
    assert(numel(g) == 33 && abs(norm(g) - 1) < 1e-13);
    assert(norm(g - fliplr(g)) < 1e-12 && all(isfinite(g)));
    impulse = zeros(29, 1);
    impulse(14) = 1;
    tx = esprit.chain.convolution_TX(impulse, g, 2);
    rx = esprit.chain.convolution_RX(tx, g, 2);
    assert(isequal(size(rx), size(impulse)) && abs(rx(14) - 1) < 1e-12);
    assert(max(abs(rx - impulse)) < 0.002);  % Finite pulse truncation
end

function testExactRecovery()
    % Three orthogonal snapshots, with fewer snapshots than sensors.
    theta = [60, -20, 15];
    X = propagation(eye(3), theta, 10, 0.47);
    [estimated, info] = esprit.estimate(X, 3, 0.47);
    assert(max(abs(estimated - sort(theta))) < 1e-9);
    assert(~any(info.projected));
    assert(abs(sum(info.eigenvalues) - norm(X, 'fro')^2/3) < 1e-10);
    assert(abs(esprit.estimate(aVec(-23, 4, 0.4).', 1, 0.4) + 23) < 1e-9);
end

function testWaveform()
    model = esprit.prepare(esprit.config());
    [X, frame] = esprit.simulateFrame(model, Inf);
    assert(isequal(size(frame.bits), [3, 400]));
    assert(isequal(size(frame.transmitted), [3, 231]));
    assert(isequal(size(X), [10, 100]));
    assert(isequal(frame.received, frame.noiseless));
    assert(all(frame.noiseVariance == 0));
    assert(max(abs(esprit.estimate(X, 3, 0.47) - [-20, 15, 60])) < 1e-9);
    assert(~isequal(frame.bits(1,:), frame.bits(2,:)));
end

function testNoise()
    cfg = esprit.config();
    cfg.numSymbols = 4000;
    [~, frame] = esprit.simulateFrame(esprit.prepare(cfg), 10);
    variance = mean(abs(frame.noiseless).^2, 2) * cfg.sps / 10;
    assert(norm(variance - frame.noiseVariance) < 1e-12);
    errorSamples = frame.received - frame.noiseless;
    measured = mean(abs(errorSamples).^2, 2);
    assert(max(abs(measured ./ variance - 1)) < 0.08);
end

function testSector()
    % A phase of -0.7*pi cannot come from an array with d/lambda = 0.25.
    X = exp(-1i*0.7*pi*(0:4).') * ones(1, 6);
    [theta, info] = esprit.estimate(X, 1, 0.25);
    assert(info.projected && abs(info.rawSine - 1.4) < 1e-12 && theta == 90);
end

function testParameterChecks()
    cfg = esprit.config();
    cfg.anglesDeg = [10, 10];
    expectError(@() esprit.prepare(cfg), 'esprit:DuplicateAngle');
    cfg.anglesDeg = 90;
    cfg.spacingLambda = 0.5;
    expectError(@() esprit.prepare(cfg), 'esprit:Endfire');
    expectError(@() propagation(ones(2, 4), 10, 5, 0.4), 'esprit:SourceShape');
    expectError(@() esprit.estimate(eye(2), 2, 0.47), 'esprit:SourceCount');
    expectError(@() esprit.estimate(eye(3), 1, 0.55), 'esprit:Spacing');
    expectError(@() esprit.estimate(ones(5, 7), 2, 0.4), 'esprit:Rank');
    expectError(@() esprit.estimate([0; 0; 1], 1, 0.4), 'esprit:SubarrayRank');
end

function testStatistics()
    cfg = esprit.config();
    cfg.anglesDeg = [30; -12];
    cfg.numSensors = 6;
    cfg.numTrials = 16;
    cfg.bitsPerSymbol = 2;
    cfg.snrDb = [-15; 20];
    [out, trials] = esprit.runStudy(cfg);
    assert(isequal(out.cfg.anglesDeg, [-12, 30]));
    assert(isequal(size(trials.anglesDeg), [16, 2, 2]));
    for k = 1:2
        e = trials.anglesDeg(:,:,k) - [-12, 30];
        hits = abs(e) <= cfg.toleranceDeg & ~trials.projected(:,:,k);
        for j = 1:2
            expected = norm(e(:,j)) / sqrt(cfg.numTrials);
            assert(abs(out.rmseDeg(k,j) - expected) < 1e-10);
            assert(out.successProbability(k,j) == nnz(hits(:,j))/cfg.numTrials);
        end
        assert(out.jointSuccessProbability(k) == nnz(all(hits,2))/cfg.numTrials);
    end
    assert(all(out.rmseDeg(2,:) < out.rmseDeg(1,:)));
end

function testRepeatability()
    cfg = esprit.config();
    cfg.numTrials = 4;
    cfg.snrDb = 7;
    cfg.anglesDeg = 11;
    before = rng;
    first = esprit.runStudy(cfg);
    after = rng;
    assert(isequal(before, after));
    assert(isequal(first, esprit.runStudy(cfg)));
end

function testExport()
    cfg = esprit.config();
    cfg.numTrials = 3;
    cfg.snrDb = 5;
    out = esprit.runStudy(cfg);
    path = [tempname, '.csv'];
    esprit.writeCsv(out, path);
    removeFile = onCleanup(@() delete(path)); %#ok<NASGU>
    data = dlmread(path, ',', 1, 0);
    assert(isequal(size(data), [3, 8]));
    assert(isequal(data(:,2).', cfg.anglesDeg));
    assert(norm(data(:,5).' - out.rmseDeg) < 1e-9);
end

function expectError(operation, identifier)
    try
        operation();
    catch issue
        assert(strcmp(issue.identifier, identifier), 'Unexpected error: %s', issue.message);
        return
    end
    error('esprit:Test', 'Expected the error %s.', identifier);
end
