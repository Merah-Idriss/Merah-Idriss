% MIMO Wireless Communications | Idriss Merah | Sorbonne Universite
% Run from the project root. For the 12,000-frame sweep choose 'study'.
cfg = mimo_config('quick');
out = run_study(cfg);
write_results(out,fullfile('results','local'));
berFigure = plot_ber(out);
trace = inspect_frame();
