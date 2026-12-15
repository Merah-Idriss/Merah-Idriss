function X = encode(s,mode)
%ENCODE Unit-energy QAM columns to time x transmit antenna x frame.
    [N,F] = size(s);
    if strcmp(mode,'siso')
        X = reshape(s,N,1,F);
        return
    end
    if mod(N,2), error('mimo:Pairs','Two-transmit schemes require symbol pairs.'); end
    s1 = reshape(s(1:2:end,:),N/2,1,F);
    s2 = reshape(s(2:2:end,:),N/2,1,F);
    switch mode
        case 'alamouti'
            % Rows are consecutive slots. Columns are antennas.
            X = zeros(N,2,F);
            X(1:2:end,1,:) = s1;
            X(1:2:end,2,:) = s2;
            X(2:2:end,1,:) = -conj(s2);
            X(2:2:end,2,:) =  conj(s1);
        case 'sm'
            X = cat(2,s1,s2);
        otherwise
            error('mimo:Mode','Unknown space-time mapping.');
    end
    X = X/sqrt(2);    % fixed total energy across transmit antennas
end
