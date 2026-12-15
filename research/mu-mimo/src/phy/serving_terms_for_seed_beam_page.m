function [Smean, Imean] = serving_terms_for_seed_beam_page(Hb_page, uu, Wgrp, P_Tx)
%SERVING_TERMS_FOR_SEED_BEAM_PAGE Compute desired and intra-group power for a tagged scheduled user.
if isempty(Wgrp)
    Smean = 0;
    Imean = 0;
    return;
end

I = size(Wgrp,2);
hTag = Hb_page(:,uu);

G = (conj(hTag).' * Wgrp);
Pvec = (P_Tx / I) * abs(G).^2;

Smean = real(Pvec(1));
Imean = real(sum(Pvec(2:end)));
end
