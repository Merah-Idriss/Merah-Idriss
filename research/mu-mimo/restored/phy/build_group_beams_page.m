function Wgrp = build_group_beams_page(Hb_page,grp,Eh_norm2)
% MRT normalization uses mean channel energy across Monte Carlo pages.
Wgrp = Hb_page(:,grp) ./ reshape(sqrt(max(Eh_norm2(grp),eps)),1,[]);
end
