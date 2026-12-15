function Zinst = pairwise_Z_inst(Hb_page)
% Squared normalized similarities for one page. Users are columns.
G = Hb_page' * Hb_page;
n2 = real(diag(G));
Zinst = real(abs(G).^2 ./ max(n2*n2.',eps));
Zinst(1:size(G,1)+1:end) = 0;
end
