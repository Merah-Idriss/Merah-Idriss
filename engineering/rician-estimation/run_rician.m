function data = run_rician(show)
% RUN_RICIAN Compare finite-sample K estimators and frequency stirring.
if nargin==0, show = true; end
state = rng;
restore = onCleanup(@() rng(state)); %#ok<NASGU>
rng(12);
n = 30;
trials = 6000;
data.K = [0 .1 .3 1 3 10];
for j = 1:numel(data.K)
    h = sqrt(data.K(j)) + (randn(n,trials)+1i*randn(n,trials))/sqrt(2);
    e = k_estimators(h,1);
    data.means(j,:) = mean([e.known;e.unknown;e.correctedKnown;e.correctedUnknown],2)';
    if data.K(j)==1
        % Independent columns grouped as frequency bins, with common K.
        data.single = e.correctedUnknown;
        data.averaged = mean(reshape(data.single,10,[]),1);
    end
end
if show
    figure;
    subplot(1,2,1);
    plot(data.K,data.means-data.K(:),'o-');
    xlabel('True K (linear)'); ylabel('Mean error');
    legend('Known power','Unknown power','Corrected known','Corrected unknown');
    grid on;
    subplot(1,2,2);
    for v = {data.single,data.averaged}
        x = sort(v{1});
        stairs(x,(1:numel(x))/numel(x)); hold on;
    end
    xlabel('Estimated K at K = 1'); ylabel('Empirical CDF');
    legend('One frequency','Ten independent frequencies'); grid on;
end
end
