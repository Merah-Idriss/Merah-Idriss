function estimates = detect(Y,H,N0,mode)
%DETECT Recover serial unit-energy QAM symbols from matched-filter samples.
%   Each cell is symbols x frames. SM returns {ZF, gain-corrected MMSE}.
    [T,nr,F] = size(Y);
    switch mode
        case 'siso'
            h = reshape(H,1,F);
            estimates = {reshape(Y,T,F).*conj(h)./max(abs(h).^2,realmin)};
        case 'alamouti'
            % Stack y_odd with conj(y_even) and apply the orthogonal combiner.
            y1 = Y(1:2:end,:,:);
            y2 = conj(Y(2:2:end,:,:));
            h1 = permute(H(:,1,:),[2 1 3]);
            h2 = permute(H(:,2,:),[2 1 3]);
            power = sum(abs(h1).^2 + abs(h2).^2,2);
            c = sqrt(2)./max(power,realmin);
            s1 = c.*sum(conj(h1).*y1 + h2.*y2,2);
            s2 = c.*sum(conj(h2).*y1 - h1.*y2,2);
            z = zeros(T,F);
            z(1:2:end,:) = reshape(s1,T/2,F);
            z(2:2:end,:) = reshape(s2,T/2,F);
            estimates = {z};
        case 'sm'
            % Both detectors see exactly the same samples and channel estimate.
            zf = zeros(2*T,F);
            mmse = zeros(2*T,F);
            for f = 1:F
                A = H(:,:,f)/sqrt(2);
                R = reshape(Y(:,:,f),T,nr).';
                Z = pinv(A)*R;
                zf(:,f) = Z(:);
                if N0 == 0
                    mmse(:,f) = Z(:);
                else
                    W = (A'*A + N0*eye(2)) \ A';
                    % Undo shrinkage before slicing the inner/outer 16-QAM levels.
                    gain = real(diag(W*A));
                    gain(gain <= eps) = 1;
                    Z = (W*R)./gain;
                    mmse(:,f) = Z(:);
                end
            end
            estimates = {zf,mmse};
        otherwise
            error('mimo:Mode','Unknown receiver.');
    end
end
