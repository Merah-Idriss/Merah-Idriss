function [Xi_dB] = lognrSoS(BS_locs, UE_locs, L, dcor, sigma_dB)
%LOGNRSOS Dual-mobility SoS shadowing (exponential ACF), XY plane, no seeding.
%
% Inputs:
%   BS_locs  : 3×N_BS or N_BS×3 (Tx positions); only x,y used
%   UE_locs  : 3×N_UE or N_UE×3 (Rx positions); only x,y used
%   L        : number of sinusoids (e.g., 100–400)
%   dcorTx   : decorrelation distance at Tx (m)
%   dcorRx   : decorrelation distance at Rx (m)
%   sigma_dB : shadowing std dev in dB
%
% Outputs:
%   Z        : N_BS×N_UE approx. N(0,1) correlated field
%   Xi_dB    : N_BS×N_UE shadowing in dB (sigma_dB * Z)
%   Xi_lin   : N_BS×N_UE multiplicative power gain (10.^(Xi_dB/10))



    % Ensure 3×N layout
    if size(BS_locs,1) ~= 3 && size(BS_locs,2) == 3, BS_locs = BS_locs.'; end
    if size(UE_locs,1) ~= 3 && size(UE_locs,2) == 3, UE_locs = UE_locs.'; end
    assert(size(BS_locs,1)==3 && size(UE_locs,1)==3, 'Positions must be 3×N or N×3.');

    % Use only XY
    cTx = BS_locs(1:2,:);              % 2×N_BS
    cRx = UE_locs(1:2,:);              % 2×N_UE
    N_BS = size(cTx,2);  %#ok<NASGU>
    N_UE = size(cRx,2);  %#ok<NASGU>

    % Random phases ?_l ~ U(-?, ?)
    phi = -pi + 2*pi*rand(1, L);

    % Spatial frequencies for exponential ACF (independent Tx/Rx sets)
    fTx = genSpatialFreqs2D(L, dcor);   % 2×L
    fRx = genSpatialFreqs2D(L, dcor);   % 2×L

    % Inner products
    dotTx = (cTx.') * fTx;     % N_BS × L
    dotRx = (cRx.') * fRx;     % N_UE × L

    % Vectorized SoS accumulation using cos(a+b)=cos a cos b - sin a sin b
    thetaTx  = 2*pi*dotTx;                           % N_BS × L
    thetaRxP = bsxfun(@plus, 2*pi*dotRx, phi);       % N_UE × L

    Ac = cos(thetaTx);   As = sin(thetaTx);          % N_BS × L
    Bc = cos(thetaRxP);  Bs = sin(thetaRxP);         % N_UE × L

    Z = (Ac * Bc.' - As * Bs.');                     % N_BS × N_UE
    Z = sqrt(2/L) * Z;                               % ? N(0,1)

    % Apply shadowing std
    Xi_dB  = sigma_dB * Z;
end
