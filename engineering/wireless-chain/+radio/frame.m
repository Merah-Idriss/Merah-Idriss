function p = frame(nPilots)
%FRAME Build the Session 5 transmission and keep the receiver reference.
    if nargin < 1, nPilots = 10; end
    validateattributes(nPilots,{'numeric'},{'scalar','nonnegative','integer'});
    p.b = 4;
    p.sps = 2;
    p.symbolRateHz = 100e6;
    p.g = radio.raised_cosine(.5,16,p.sps,'sqrt');
    p.nPilots = nPilots;
    p.bits = randi([0,1],p.b*1000,1);
    train = randi([0,1],p.b*nPilots,1);
    p.symbols = radio.mapping_QAM([train;p.bits],p.b);
    p.tx = radio.convolution_TX(p.symbols,p.g,p.sps);
end
