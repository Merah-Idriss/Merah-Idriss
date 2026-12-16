function plot_sessions(r)
%PLOT_SESSIONS One diagnostic per session. Skip zero BER on log axes.
    figure('Name','Wireless link','Color','w');
    subplot(2,3,1);
    y = r.symbols.ber;
    y(y==0) = NaN;
    semilogy(r.symbols.snrDb,y,'o-',r.symbols.snrDb,r.symbols.qpskTheory,'k--');
    xlabel('E_s/N_0 (dB)'); ylabel('BER'); grid on;
    legend('QPSK','16-QAM','QPSK theory');
    subplot(2,3,2);
    p = r.pulses;
    plot(p.t,p.rc/max(p.rc),p.t,p.rrc/max(p.rrc),'--'); grid on;
    xlabel('Time / T'); ylabel('Peak-normalized pulse'); legend('RC','RRC');
    subplot(2,3,3);
    w = r.waveform;
    plot(real(w.filtered),'-'); hold on;
    plot(w.indices,real(w.samples),'o'); xlim([w.indices(1),w.indices(21)]);
    xlabel('Sample'); ylabel('In-phase component'); grid on;
    subplot(2,3,4);
    h = [r.fading.rayleigh(:),r.fading.rician(:)];
    plot(sort(abs(h)),(1:size(h,1))'/size(h,1)); grid on;
    xlabel('Envelope'); ylabel('CDF'); legend('Rayleigh','Rice');
    subplot(2,3,5);
    z = r.link.lastFrame.equalized(:,2);
    plot(real(z),imag(z),'.'); axis equal; grid on;
    xlabel('I'); ylabel('Q'); title('After LS equalization');
    subplot(2,3,6);
    c = r.capture.correlation;
    plot(0:numel(c)-1,c/max(c)); grid on;
    xlabel('Lag (samples)'); ylabel('Relative correlation');
end
