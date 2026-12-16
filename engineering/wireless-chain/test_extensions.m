function test_extensions()
%TEST_EXTENSIONS Verify that all three projects use the same waveform.
%   Requires the neighboring esprit and mimo-link directories.
    here = fileparts(mfilename('fullpath'));
    before = path;
    state = rng;
    cleanup = onCleanup(@() restore(before,state)); %#ok<NASGU>
    addpath(fullfile(here,'..','esprit'),fullfile(here,'..','mimo-link'));
    rng(6,'twister');
    model = esprit.prepare(esprit.config());
    [X,frame] = esprit.simulateFrame(model,Inf);
    c = model.cfg;
    b = frame.bits.';
    s = radio.mapping_QAM(b,c.bitsPerSymbol);
    g = radio.raised_cosine(c.rolloff,c.spanSymbols,c.sps,'sqrt');
    tx = radio.convolution_TX(s,g,c.sps);
    assert(isequal(tx,frame.transmitted.'));
    assert(isequal(tx,chain.convolution_TX(chain.mapping_QAM(b,4),g,c.sps)));
    samples = radio.convolution_RX(frame.received.',g,c.sps,c.numSymbols);
    assert(norm(X-samples.','fro') < 1e-10);
    angles = esprit.estimate(X,model.numSources,c.spacingLambda);
    assert(max(abs(angles-c.anglesDeg))<1e-8);
    fprintf('Waveform and 10-sensor ESPRIT extension agree.\n');
end

function restore(before,state)
    path(before);
    rng(state);
end
