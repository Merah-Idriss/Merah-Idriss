% Digital predistortion by indirect learning
% Idriss Merah | Sorbonne Universite | Reconstructed MATLAB example
% Change 'script' to 'slides' to use the presentation's signal settings.
result = run_dpd('script', true);

% Keep the main outputs available for interactive work.
param = result.model;
NMSE = result.feedbackNMSE;   % Historical metric in NMSE.Mag
