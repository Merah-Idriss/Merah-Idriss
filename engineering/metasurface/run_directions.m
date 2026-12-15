function out = run_directions(snrDb,show)
% RUN_DIRECTIONS Synthetic frequency-diverse aperture with known pilots.
if nargin<1, snrDb=20; end
if nargin<2, show=true; end
seed = rng;
restore = onCleanup(@() rng(seed)); %#ok<NASGU>
rng(33);
frequency = linspace(4e9,6e9,220)';
out.grid = -70:70;
out.truth = [-28 5 31];
% Each frequency combines the radiating elements with different complex
% weights. This analytic dictionary replaces measured or full-wave fields.
x = ((0:23)-11.5)*.025;
weight = exp(2i*pi*rand(numel(frequency),numel(x)));
D = zeros(numel(frequency),numel(out.grid));
for k = 1:numel(frequency)
    D(k,:) = weight(k,:)*exp(2i*pi*frequency(k)/3e8*x.'*sind(out.grid));
end
D = D./sqrt(sum(abs(D).^2,1));
[~,idx] = ismember(out.truth,out.grid);
S = 2*(rand(3,25)>.5)-1;
Y = D(:,idx)*diag([.3+.2i .2+.5i .23+.08i])*S;
sigma = sqrt(mean(abs(Y(:)).^2)/(2*10^(snrDb/10)));
Y = Y + sigma*(randn(size(Y))+1i*randn(size(Y)));
[detected,out.score] = match_directions(D,S,Y);
out.estimate = out.grid(detected);
if show
    plot(out.grid,out.score); grid on;
    xlabel('Angle from broadside (deg)'); ylabel('Normalized correlation');
    legend('Pilot 1','Pilot 2','Pilot 3');
end
end
