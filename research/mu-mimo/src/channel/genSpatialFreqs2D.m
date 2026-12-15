function f2 = genSpatialFreqs2D(L, dcor)
    % Monte Carlo sampling per exponential ACF:
    % U ~ U(0,1), ? ~ U(-?/2, ?/2)
    U    = rand(1, L);
    beta = (rand(1, L) - 0.5) * pi;

    % f_l = (1/(2? d_cor)) * sqrt( 1/(1-U)^2 - 1 )
    fl = (1./(2*pi*dcor)) .* sqrt( 1./(1 - U).^2 - 1 );

    % 2D frequency vector: [f_l cos?; f_l sin?]
    f2 = [ fl .* cos(beta) ;
           fl .* sin(beta) ];
end
