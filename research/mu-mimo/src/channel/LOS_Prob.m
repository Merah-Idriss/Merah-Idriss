function p_LOS = LOS_Prob(d2D, scenario, h_UT)
% Returns the LOS probability for a given 2D distance and scenario
% Inputs:
%   d2D     - 2D distance(s) [m], can be scalar or vector
%   scenario - 'RMa', 'UMi', or 'UMa'
%   h_UT     - UE height [m], required only for 'UMa'

if nargin < 3
    h_UT = 1.5; % default UE height in meters
end

switch lower(scenario)
    case 'rma' % Rural Macro
        p_LOS = zeros(size(d2D));
        below_10 = d2D <= 10;
        above_10 = ~below_10;
        p_LOS(below_10) = 1;
        p_LOS(above_10) = exp(-(d2D(above_10) - 10) / 1000);

    case 'umi' % Urban Micro (street canyon)
        p_LOS = zeros(size(d2D));
        below_18 = d2D <= 18;
        above_18 = ~below_18;
        p_LOS(below_18) = 1;
        p_LOS(above_18) = (18 ./ d2D(above_18)) + ...
            exp(-d2D(above_18) / 36) .* (1 - 18 ./ d2D(above_18));

    case 'uma' % Urban Macro
        % Calculate h'_UT as in 3GPP (clipped between 13m and 23m)
        h_UT_prime = min(max(h_UT, 13), 23);
        C = (h_UT_prime - 13) / 10;

        p_LOS = zeros(size(d2D));
        below_18 = d2D <= 18;
        above_18 = ~below_18;
        p_LOS(below_18) = 1;
        p_LOS(above_18) = (18 ./ d2D(above_18)) + ...
            C .* exp(-d2D(above_18) / 63) .* (1 - 18 ./ d2D(above_18));

    otherwise
        error('Invalid scenario. Use ''RMa'', ''UMi'', or ''UMa''.');
end
end
