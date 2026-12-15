function out = run_dpd(preset, makePlots)
%RUN_DPD Train and evaluate the archived digital predistortion experiment.
%   out = run_dpd('script', true)  uses main.m from the original archive.
%   out = run_dpd('slides', false) uses the slide settings without plots.
    if nargin < 1, preset = 'script'; end
    if nargin < 2, makePlots = true; end
    [u, pa_coeff, initial, fs, f0] = dpd_case(preset);
    [model, history] = ILA(u, pa_coeff, initial);

    % The transmitted waveform ends at the PA output.
    baseline = pa(u, pa_coeff);
    drive = predistort(u, model);
    output = pa(drive, pa_coeff);

    % The archived script also reapplied the fitted model in the feedback
    % branch. Its positive peak correction cancels under RMS matching.
    feedback = predistort(output, model);
    raw = struct('Normalize', 'off');
    out.baselineNMSE = nmse(struct('Meas', u, 'Est', baseline), raw);
    out.outputNMSE = nmse(struct('Meas', u, 'Est', output), raw);
    out.feedbackNMSE = nmse(struct('Meas', u, 'Est', feedback));

    out.preset = preset;
    out.fs = fs;
    out.f0 = f0;
    out.reference = u;
    out.pa_coeff = pa_coeff;
    out.model = model;
    out.history = history;
    out.baseline = baseline;
    out.drive = drive;
    out.output = output;
    out.feedback = feedback;

    fprintf('\n%s | %.0f kHz tone | %.0f kHz sampling | %d updates\n', ...
        preset, f0/1e3, fs/1e3, model.nIterations);
    fprintf('PA output, complex NMSE before DPD    %9.4f dB\n', out.baselineNMSE.Z);
    fprintf('PA output, complex NMSE after DPD     %9.4f dB\n', out.outputNMSE.Z);
    fprintf('Feedback, RMS-matched magnitude NMSE  %9.4f dB\n', out.feedbackNMSE.Mag);
    if makePlots
        plot_experiment(out);
    end
end

function plot_experiment(r)
    indigo = [47 49 145] / 255;
    green = [32 129 106] / 255;
    orange = [233 113 28] / 255;
    figure('Color', 'w', 'Name', 'Digital predistortion', ...
        'NumberTitle', 'off', 'Position', [80 80 1060 665]);

    subplot(2,2,1);
    idx = 1:round(3 * r.fs / r.f0);
    t = (idx - 1) * 1e6 / r.fs;
    plot(t, real(r.reference(idx)), '--', 'Color', indigo, 'LineWidth', 1.6);
    hold on;
    plot(t, real(r.output(idx)), '-', 'Color', green, 'LineWidth', 1.6);
    grid on;
    xlim([0 t(end)]); ylim([-1.3 1.65]);
    xlabel('Time (us)'); ylabel('Real part');
    title('PA output with predistortion');
    legend('Target', 'Output', 'Location', 'northeast');

    subplot(2,2,2);
    % Each displayed tone falls on an FFT bin in both presets.
    N = numel(r.reference);
    freq = (1:2:7) * r.f0;
    bins = 1 + round(freq * N / r.fs);
    spectra = abs(fft([r.baseline, r.output], [], 1)) / N;
    bars = bar(freq / 1e3, 20 * log10(max(spectra(bins,:), 1e-12)));
    set(bars(1), 'FaceColor', orange, 'EdgeColor', 'none');
    set(bars(2), 'FaceColor', green, 'EdgeColor', 'none');
    set(gca, 'XTick', freq / 1e3);
    grid on;
    xlabel('Frequency (kHz)'); ylabel('Amplitude (dB re 1)');
    title('Fundamental and odd harmonics');
    legend('PA alone', 'DPD + PA', 'Location', 'southwest');

    subplot(2,2,3);
    % Map the initial state to 1 so that update 0 is visible on a log axis.
    steps = [0 1 2 5 10 20 50 100 200];
    steps = steps(steps <= r.model.nIterations);
    semilogx(1 + r.history.iteration, r.history.outputNMSEdB, ...
        'Color', indigo, 'LineWidth', 1.8);
    set(gca, 'XTick', 1 + steps, 'XTickLabel', arrayfun(@num2str, steps, ...
        'UniformOutput', false));
    xlim([1 1 + r.model.nIterations]); ylim([-22 20]);
    grid on;
    xlabel('Coefficient updates (log scale for k + 1)'); ylabel('Complex NMSE (dB)');
    title('PA output error over training');

    subplot(2,2,4);
    matched = r.feedback * (norm(r.reference) / norm(r.feedback));
    deviation = abs(abs(matched) - abs(r.reference));
    semilogy(t, max(deviation(idx), eps), 'Color', green, 'LineWidth', 1.6);
    grid on; xlim([0 t(end)]);
    xlabel('Time (us)'); ylabel('Absolute envelope error');
    title(sprintf('Feedback magnitude NMSE = %.2f dB', r.feedbackNMSE.Mag));
end
