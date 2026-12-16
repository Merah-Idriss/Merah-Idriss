function out = run_sessions(show)
%RUN_SESSIONS Exercise all six digital communications sessions in order.
%   Use run_sessions(false) for a deterministic, graphics-free run.
    if nargin < 1, show = true; end
    saved = rng;
    cleanup = onCleanup(@() rng(saved)); %#ok<NASGU>
    rng(24,'twister');
    out.symbols = session1_symbols();
    out.pulses = session2_pulses();
    out.waveform = session3_waveform();
    out.fading = session4_fading();
    out.link = session5_equalization();
    out.capture = session6_synchronization();
    if show, radio.plot_sessions(out); end
end
