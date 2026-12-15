function [H, LSF] = ChannelGen( ...
    BS_locs, UE_locs, fc, M_H, M_V, d_H, d_V, N_MC, beta, sigma_shad, dcorr, ...
    K_mu_dB, K_sigma_dB, h_BS, h_UT, scenario, ...
    nlos_mode, L_rays, ray_weights_mode, pas_dist)
% CHANNELGEN
% -------------------------------------------------------------------------
% Optimized channel generator.
%
% MATLAB 2017 compatible version.
%
% Key points in this version:
%   - interface preserved exactly
%   - UMi / UMa scenario supported
%   - optional scenario strings:
%       'umi', 'uma'           : probabilistic LoS/NLoS K-factor map
%       'umi-los', 'uma-los'   : probabilistic K-factor map + LoS angular profile
%       'umi-nlos', 'uma-nlos' : force NLoS K-factor map + NLoS angular profile
%   - finite-ray angular spreads are selected from the scenario/angular
%     profile and are NOT tied sample-by-sample to the random is_LOS map.
%   - for plain 'umi' or 'uma', the diffuse finite-ray component uses the
%     NLoS angular-spread profile by default, because the deterministic
%     LoS part is already represented separately by A_LOS.
%   - finite-ray construction uses a loop over L_rays, not over links.
% -------------------------------------------------------------------------

% -------- defaults --------
if nargin < 17 || isempty(nlos_mode),        nlos_mode = 'uncorr';   end
if nargin < 18 || isempty(L_rays),           L_rays = 16;            end
if nargin < 19 || isempty(ray_weights_mode), ray_weights_mode = 'equal'; end
if nargin < 20 || isempty(pas_dist),         pas_dist = 'gaussian';  end

c = 3e8;
lambda = c/fc;
k0 = 2*pi/lambda;

N_BS = size(BS_locs, 2);
N_UE = size(UE_locs, 2);

% -------------------------------------------------------------------------
% Scenario parsing without changing the interface
% -------------------------------------------------------------------------
scenario_in = lower(strtrim(scenario));

base_scenario = scenario_in;
force_link_state = 'prob';    % 'prob', 'los', or 'nlos'
angle_profile    = 'nlos';    % 'los' or 'nlos'

if ~isempty(strfind(scenario_in, 'uma'))
    base_scenario = 'uma';
elseif ~isempty(strfind(scenario_in, 'umi'))
    base_scenario = 'umi';
else
    error('Unknown scenario "%s". Use "umi", "uma", "umi-los", "umi-nlos", "uma-los", or "uma-nlos".', scenario);
end

if ~isempty(strfind(scenario_in, 'nlos'))
    force_link_state = 'nlos';
    angle_profile    = 'nlos';
elseif ~isempty(strfind(scenario_in, 'los'))
    % Use LoS angular spreads, but keep the K-factor map probabilistic.
    force_link_state = 'prob';
    angle_profile    = 'los';
else
    % For plain 'umi' or 'uma':
    % keep probabilistic LoS/NLoS for the Rician map,
    % but use NLoS angular spreads for the diffuse finite-ray component.
    force_link_state = 'prob';
    angle_profile    = 'nlos';
end

% === Relative geometry and distances ===
BS_locs_rep = reshape(BS_locs, [3, N_BS, 1]);   % 3 x N_BS x 1
UE_locs_rep = reshape(UE_locs, [3, 1, N_UE]);   % 3 x 1 x N_UE
diffs  = UE_locs_rep - BS_locs_rep;             % 3 x N_BS x N_UE

dx = diffs(1,:,:);
dy = diffs(2,:,:);
dz = diffs(3,:,:);

dists2 = dx.^2 + dy.^2 + dz.^2;
dists  = sqrt(dists2);
hor_dists = sqrt(dx.^2 + dy.^2);

fcGHz = fc/1e9;
dz0   = (h_BS - h_UT);

% === Pathloss + shadowing ===
switch base_scenario

    case 'umi'
        dBP = (2*pi*h_BS*h_UT*fc)/c;

        % Single-slope approximation controlled by beta.
        PL1 = 32.4 + 10*beta*log10(max(dists,1)) + 20*log10(fcGHz);

        % Preserve the piecewise urban-microcell loss convention.
        PL2 = PL1;

    case 'uma'
        hBS_eff = h_BS;
        hUT_eff = h_UT;
        dBP = (2*pi*hBS_eff*hUT_eff*fc)/c;

        % First branch controlled by beta.
        % For a UMa LOS-like single slope, beta around 2.2.
        % For a UMa effective mixed/single-slope model, beta around 2.4.
        % For UMa NLOS optional single slope, beta around 3.0.
        PL1 = 28.0 + 10*beta*log10(max(dists,1)) + 20*log10(fcGHz);

        % Second branch kept for continuity if d > dBP.
        % If you want pure single-slope behavior, set PL2 = PL1.
        PL2 = 28.0 + 38*log10(max(dists,1)) + 20*log10(fcGHz) ...
            - 9*log10(dBP.^2 + dz0.^2);

    otherwise
        error('Unknown base scenario "%s".', base_scenario);
end

use_PL1 = (hor_dists <= dBP);
PL = PL1 .* use_PL1 + PL2 .* (~use_PL1);

PL_dB = reshape(PL, [N_BS, N_UE]);

% === Shadowing ===
Xi_dB = lognrSoS(BS_locs, UE_locs, 100, dcorr, sigma_shad);
shadowing_dB  = Xi_dB;                               % N_BS x N_UE
total_loss_dB = PL_dB + shadowing_dB;
BETA = 10.^(-total_loss_dB/10);                      % N_BS x N_UE
LSF  = BETA;

% === LoS probability + K-factor map ===
dists_mat = reshape(dists, [N_BS, N_UE]);
p_LOS  = LOS_Prob(dists_mat, base_scenario, h_UT);

switch force_link_state
    case 'prob'
        is_LOS = rand(N_BS, N_UE) < p_LOS;

    case 'los'
        is_LOS = true(N_BS, N_UE);

    case 'nlos'
        is_LOS = false(N_BS, N_UE);

    otherwise
        error('Invalid force_link_state.');
end

% === K-factor map ===
% LoS links have a Rician K-factor.
% NLoS links have K = 0 in linear scale, i.e., purely Rayleigh diffuse part.

K_LOS_dB = K_mu_dB + K_sigma_dB*randn(N_BS, N_UE);
K_LOS    = 10.^(K_LOS_dB/10);

K_NLOS = 0;                         % linear scale
K_map  = K_NLOS * ones(N_BS, N_UE); % initialize all links as NLoS
K_map(is_LOS) = K_LOS(is_LOS);      % overwrite LoS links

% === Array geometry (UPA M_H x M_V) ===
N_Tx = M_H * M_V;

[m_h, m_v] = meshgrid(0:M_H-1, 0:M_V-1);

ant_pos = [zeros(N_Tx,1), d_H*m_h(:), d_V*m_v(:)];    % N_Tx x 3

ax = ant_pos(:,1);
ay = ant_pos(:,2);
az = ant_pos(:,3);

% === Nominal angles from geometry ===
azimuths   = atan2(dy, dx);                           % 1 x N_BS x N_UE
elevations = atan2(dz, max(hor_dists, eps));          % 1 x N_BS x N_UE

% === LoS steering ===
kx = cos(elevations).*cos(azimuths);
ky = cos(elevations).*sin(azimuths);
kz = sin(elevations);

ph_LOS = k0 * ( ...
    reshape(ax,[N_Tx,1,1]) .* kx + ...
    reshape(ay,[N_Tx,1,1]) .* ky + ...
    reshape(az,[N_Tx,1,1]) .* kz );

A_LOS = exp(1i*ph_LOS);                               % N_Tx x N_BS x N_UE

% =========================================================================
% Scenario angular-spread model
% =========================================================================
% Important convention:
%   ASA controls azimuth / horizontal spread.
%   ZSA controls elevation / vertical spread in this implementation.
%
% The angular spread is selected from the scenario and angular profile,
% not from the random is_LOS map link-by-link.
% =========================================================================

[mu_lgASA, sigma_lgASA, mu_lgZSA, sigma_lgZSA] = ...
    get_angular_spread_params(base_scenario, angle_profile, fcGHz);

lgASA = mu_lgASA + sigma_lgASA .* randn(N_BS, N_UE);
lgZSA = mu_lgZSA + sigma_lgZSA .* randn(N_BS, N_UE);

ASA_deg = 10.^lgASA;
ZSA_deg = 10.^lgZSA;

ASA_rad = max(deg2rad(ASA_deg), 1e-4);
ZSA_rad = max(deg2rad(ZSA_deg), 1e-4);

ASA_rad_ = reshape(ASA_rad, [1, N_BS, N_UE]);
ZSA_rad_ = reshape(ZSA_rad, [1, N_BS, N_UE]);

% === NLoS construction ===
switch lower(nlos_mode)

    case 'uncorr'
        % Fully vectorized i.i.d. Rayleigh.
        H_nlos = (randn(N_Tx, N_BS, N_UE, N_MC) + ...
            1i*randn(N_Tx, N_BS, N_UE, N_MC)) / sqrt(2);

    case 'finite-ray'
        pas_dist = lower(pas_dist);

        az0_ = reshape(azimuths,   [1, N_BS, N_UE]);
        el0_ = reshape(elevations, [1, N_BS, N_UE]);

        switch pas_dist

            case 'gaussian'
                dth = ASA_rad_ .* randn(L_rays, N_BS, N_UE);
                del = ZSA_rad_ .* randn(L_rays, N_BS, N_UE);

            case 'laplacian'
                U1 = rand(L_rays, N_BS, N_UE);
                U2 = rand(L_rays, N_BS, N_UE);

                b_az = ASA_rad_ / sqrt(2);
                b_el = ZSA_rad_ / sqrt(2);

                dth = b_az .* sign(U1-0.5) .* ...
                    log(max(1 - 2*abs(U1-0.5), eps));

                del = b_el .* sign(U2-0.5) .* ...
                    log(max(1 - 2*abs(U2-0.5), eps));

            otherwise
                error('pas_dist must be ''gaussian'' or ''laplacian''.');
        end

        % th is azimuth, el is elevation.
        th = az0_ + dth;                     % L_rays x N_BS x N_UE
        el = el0_ + del;                     % L_rays x N_BS x N_UE

        el = max(min(el,  pi/2), -pi/2);
        th = wrap_to_pi_local(th);

        % Ray weights
        switch lower(ray_weights_mode)

            case 'equal'
                ptilde = ones(L_rays, N_BS, N_UE) / L_rays;

            case 'pdf'
                switch pas_dist

                    case 'gaussian'
                        p_az = exp(-0.5 * ((th - az0_) ./ max(ASA_rad_, 1e-9)).^2);
                        p_el = exp(-0.5 * ((el - el0_) ./ max(ZSA_rad_, 1e-9)).^2);

                    case 'laplacian'
                        if ~exist('b_az','var')
                            b_az = ASA_rad_ / sqrt(2);
                            b_el = ZSA_rad_ / sqrt(2);
                        end

                        p_az = exp(-abs(th - az0_) ./ max(b_az, 1e-9));
                        p_el = exp(-abs(el - el0_) ./ max(b_el, 1e-9));
                end

                ptilde = p_az .* p_el;
                ptilde = ptilde ./ max(sum(ptilde,1), 1e-12);

            otherwise
                error('ray_weights_mode must be ''equal'' or ''pdf''.');
        end

        % Direction cosines
        kx_r = cos(el).*cos(th);             % L_rays x N_BS x N_UE
        ky_r = cos(el).*sin(th);
        kz_r = sin(el);

        % -----------------------------------------------------------------
        % Vectorized finite-ray summation over links, loop only over rays
        % -----------------------------------------------------------------
        % For each link p and MC page r:
        %
        %   h_p(r) = sum_{ell=1}^{L_rays} a_{ell,p} g_{ell,r,p}
        %
        % This avoids the loop over P = N_BS*N_UE links.
        % -----------------------------------------------------------------

        P = N_BS * N_UE;

        kx_p = reshape(kx_r, [L_rays, P]);
        ky_p = reshape(ky_r, [L_rays, P]);
        kz_p = reshape(kz_r, [L_rays, P]);

        % Ray gains: G is L_rays x N_BS x N_UE x N_MC
        G = (randn(L_rays, N_BS, N_UE, N_MC) + ...
            1i*randn(L_rays, N_BS, N_UE, N_MC)) / sqrt(2);

        G = G .* sqrt(ptilde);

        % G_pages is L_rays x N_MC x P
        G_pages = reshape(permute(G, [1 4 2 3]), [L_rays, N_MC, P]);

        % H_pages is N_Tx x N_MC x P
        H_pages = complex(zeros(N_Tx, N_MC, P));

        for ell = 1:L_rays

            ph_l = k0 * ( ...
                reshape(ax,[N_Tx,1,1]) .* reshape(kx_p(ell,:), [1,1,P]) + ...
                reshape(ay,[N_Tx,1,1]) .* reshape(ky_p(ell,:), [1,1,P]) + ...
                reshape(az,[N_Tx,1,1]) .* reshape(kz_p(ell,:), [1,1,P]) );

            A_l = exp(1i * ph_l);                         % N_Tx x 1 x P
            G_l = reshape(G_pages(ell,:,:), [1, N_MC, P]); % 1 x N_MC x P

            H_pages = H_pages + bsxfun(@times, A_l, G_l);  % N_Tx x N_MC x P

        end

        H_pages = reshape(H_pages, [N_Tx, N_MC, N_BS, N_UE]);
        H_nlos  = permute(H_pages, [1 3 4 2]);     % N_Tx x N_BS x N_UE x N_MC

    otherwise
        error('nlos_mode must be ''uncorr'' or ''finite-ray''.');
end

% === Rician combination + LSF ===
K4 = reshape(K_map, [1, N_BS, N_UE, 1]);
B4 = reshape(BETA,  [1, N_BS, N_UE, 1]);

A_LOS4 = reshape(A_LOS, [N_Tx, N_BS, N_UE, 1]);

scale_los  = sqrt(K4 ./ (K4 + 1));
scale_nlos = sqrt(1 ./ (K4 + 1));

H_comb = scale_los .* A_LOS4 + scale_nlos .* H_nlos;

H = sqrt(B4) .* H_comb / sqrt(N_Tx);

end

%% =========================================================================
% Local helper: angular spread parameters
% =========================================================================
function [mu_lgASA, sigma_lgASA, mu_lgZSA, sigma_lgZSA] = ...
    get_angular_spread_params(base_scenario, angle_profile, fcGHz)

base_scenario = lower(strtrim(base_scenario));
angle_profile = lower(strtrim(angle_profile));

switch base_scenario

    case 'umi'
        % UMi-like angular spread parameters.
        % lgASA = log10(ASA / 1 deg)
        % lgZSA = log10(ZSA / 1 deg)

        logf = log10(1 + fcGHz);

        switch angle_profile

            case 'los'
                mu_lgASA     = -0.08*logf + 1.73;
                sigma_lgASA  =  0.014*logf + 0.28;

                mu_lgZSA     = -0.10*logf + 0.73;
                sigma_lgZSA  = -0.04*logf + 0.34;

            case 'nlos'
                mu_lgASA     = -0.08*logf + 1.81;
                sigma_lgASA  =  0.05*logf + 0.30;

                mu_lgZSA     = -0.04*logf + 0.92;
                sigma_lgZSA  =  0.07*logf + 0.41;

            otherwise
                error('Unknown angle_profile "%s".', angle_profile);
        end

    case 'uma'
        % UMa-like angular spread parameters.
        % lgASA = log10(ASA / 1 deg)
        % lgZSA = log10(ZSA / 1 deg)

        logf = log10(fcGHz);

        switch angle_profile

            case 'los'
                mu_lgASA     = 1.76;
                sigma_lgASA  = 0.19;

                mu_lgZSA     = 0.96;
                sigma_lgZSA  = 0.15;

            case 'nlos'
                mu_lgASA     = 2.04 - 0.25*logf;
                sigma_lgASA  = 0.17 - 0.03*logf;

                mu_lgZSA     = -0.2856*logf + 1.445;
                sigma_lgZSA  = 0.17;

            otherwise
                error('Unknown angle_profile "%s".', angle_profile);
        end

    otherwise
        error('Unknown base_scenario "%s".', base_scenario);
end

sigma_lgASA = max(sigma_lgASA, 1e-6);
sigma_lgZSA = max(sigma_lgZSA, 1e-6);

end

%% =========================================================================
% Local helper: wrap angle to [-pi, pi]
% =========================================================================
function x = wrap_to_pi_local(x)

x = mod(x + pi, 2*pi) - pi;

end
