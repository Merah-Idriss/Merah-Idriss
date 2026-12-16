function H = generate_channel(nFrames,kind,K,nRx,nTx)
%GENERATE_CHANNEL Flat block fading from Sessions 4/5, with optional antenna axes.
%   K is linear. Output size is nRx x nTx x nFrames. With the original
%   three-argument SISO signature the output is a 1 x nFrames row.
    scalarCall = nargin == 3;
    if scalarCall, nRx = 1; nTx = 1; end
    validateattributes(K,{'numeric'},{'real','finite','scalar','nonnegative'});
    % Two independent draws are required for a circular complex Gaussian.
    G = (randn(nRx,nTx,nFrames)+1i*randn(nRx,nTx,nFrames))/sqrt(2);
    switch lower(kind)
        case 'rayleigh'
            H = G;
        case {'rice','rician'}
            % Single plane wave, half-wavelength ULAs and lab phase pi.
            % Unit-modulus steering vectors give unit mean power per link.
            ar = exp(1i*pi*(0:nRx-1).'*sind(-25));
            at = exp(1i*pi*(0:nTx-1).'*sind(20));
            Hlos = exp(1i*pi)*(ar*at');
            H = sqrt(K/(K+1))*Hlos + sqrt(1/(K+1))*G;
        otherwise
            error('radio:Channel','Choose Rayleigh or Rician (Rice).');
    end
    if scalarCall, H = reshape(H,1,[]); end
end
