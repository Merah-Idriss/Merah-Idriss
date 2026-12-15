function out = run_grouping(epsilon)
% RUN_GROUPING Evaluate a two-cell MU-MIMO scheduling threshold.
% Returns separate activity estimates and pooled summary statistics.
if nargin==0, epsilon=.4; end
assert(isscalar(epsilon) && epsilon>=0 && epsilon<=1);
previous = path;
seed = rng;
restorePath = onCleanup(@() path(previous)); %#ok<NASGU>
restoreSeed = onCleanup(@() rng(seed)); %#ok<NASGU>
root = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(root,'src')),genpath(fullfile(root,'restored')));
rng(41,'twister');
[bs,users,cells,p] = two_cells();
users = users(:,:,1:2);                  % both pages include active users
p.N_real = size(users,3);
p.eps_greedy = epsilon;
p.N_hazardCal = 80;
p.N_MC = 24;
p.N_group_pages = 12;
p.lambda_d = 6e-4;                      % arrivals per square metre per second
area = 200*100;
% State n is the number of transfers present. The scheduled rank i is
% random conditional on n and limited by the number of transmit streams.
rank = BuildRankPMF(bs,cells,p);
rates = ComputeStateRatesPerReal(bs,users,cells,cells,rank,p,area);
fp = SolveActivityFixedPointPerReal(rates,bs,cells,p);
if ~all(fp.converged_real(:)) || ~all(fp.stableCell_real(:))
    error('grouping:load','A realization failed to converge or is overloaded.');
end
rates = FinalizeRatesPerReal(rates,fp,p);
out.epsilon = epsilon;
out.activity = fp.Theta_real;
out.rankPMF = rank.p_hazard;
out.flow = PostProcessThroughputPerReal(bs,cells,rates,fp,p,area);
out.power = ComputePowerConsumptionMRT(rates,fp,p);
if nargout==0
    fprintf('Threshold %.2f   User coverage %.2f%%   Mean flow rate %.2f Mb/s\n', ...
        epsilon,100*out.flow.coverage_user,out.flow.mean_throughput/1e6);
end
end
