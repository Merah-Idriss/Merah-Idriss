function [uniform,normal,restore] = bsapChannelRandom(seed)
%BSAPCHANNELRANDOM Local random draws, with a guarded Octave fallback.
% Retain RESTORE until the caller has finished drawing.  MATLAB uses an
% independent RandStream; Octave restores the original global RNG on return.
if exist('RandStream','class') == 8
    stream = RandStream('mt19937ar','Seed',double(seed));
    uniform = @(varargin) rand(stream,varargin{:});
    normal = @(varargin) randn(stream,varargin{:});
    restore = [];
else
    previous = rng;
    restore = onCleanup(@() rng(previous));
    rng(double(seed),'twister');
    uniform = @(varargin) rand(varargin{:});
    normal = @(varargin) randn(varargin{:});
end
end
