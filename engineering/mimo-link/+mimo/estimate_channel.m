function Hhat = estimate_channel(Yp,P)
%ESTIMATE_CHANNEL Least squares with time on rows of the pilot matrix.
%   Yp = P*H.' + N. The final permutation is a nonconjugating transpose.
    [L,nr,F] = size(Yp);
    nt = size(P,2);
    if size(P,1) ~= L || rank(P) ~= nt
        error('mimo:Pilots','Pilot columns must be independent and match Yp.');
    end
    Ht = P \ reshape(Yp,L,[]);
    Hhat = permute(reshape(Ht,nt,nr,F),[2 1 3]);
end
