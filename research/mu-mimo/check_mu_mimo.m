function check_mu_mimo()
% CHECK_MU_MIMO Test analytic limits and an end-to-end scheduler example.
previous = path;
restore = onCleanup(@() path(previous)); %#ok<NASGU>
root = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(root,'src')),genpath(fullfile(root,'restored')),fullfile(root,'tests'));
test_metrics();
test_unpooled();
F = empirical_cdf_on_grid_fast([0;2;2;3],[0;2;3]);
assert(isequal(F,[.25;.75;1]));
a = run_grouping(0);
b = run_grouping(1);
assert(all(a.rankPMF(1,2,:)==1) && all(b.rankPMF(2,2,:)==1));
assert(all(b.activity(:)>0 & b.activity(:)<1));
end
