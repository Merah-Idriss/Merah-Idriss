function check_portfolio()
% CHECK_PORTFOLIO Run the ten portable numerical checks without opening any figures.
root = fileparts(mfilename('fullpath'));
cwd = pwd;
old = path;
seed = rng;
restore = onCleanup(@() restore_session(cwd,old,seed)); %#ok<NASGU>
cd(fullfile(root,'research','ran-pruning')); test_ndi();
cd(fullfile(root,'research','mu-mimo')); check_mu_mimo();
cd(fullfile(root,'engineering','wireless-chain')); test_sessions(); test_extensions();
cd(fullfile(root,'engineering','esprit')); clear run_tests; run_tests();
cd(fullfile(root,'engineering','mimo-link')); clear run_tests; run_tests();
cd(fullfile(root,'engineering','predistortion')); test_dpd();
cd(fullfile(root,'engineering','rician-estimation'));
r = run_rician(false);
assert(max(abs(r.means(:,4)-r.K(:))./(1+r.K(:)))<.03);
assert(std(r.averaged)<.5*std(r.single));
cd(fullfile(root,'engineering','dipole'));
a = wire_current(25,100);
b = wire_current(25,200);
assert(a.residual<1e-10 && norm(a.current-flipud(a.current))<1e-10);
assert(norm(a.current-b.current,Inf)<1e-4);
cd(fullfile(root,'engineering','spatial-consistency'));
t = (0:.01:1)';
v = [100-10*t zeros(size(t)) zeros(size(t))];
p = track_paths(v,t,[0 0 0],zeros(0,3),3.5e9);
assert(max(abs(p.doppler-10*3.5e9/299792458))<1e-8);
p = run_mobility(false);
assert(p.doppler(1,1)>0 && p.doppler(end,1)<0);
cd(fullfile(root,'engineering','metasurface'));
for snr = [Inf 20]
    d = run_directions(snr,false);
    assert(isequal(d.estimate,d.truth) && max(d.score(:))<=1+1e-12);
end
fprintf('PASS  K estimates, antenna current, mobile paths and direction finding\n');
fprintf('All ten projects passed.\n');
end

function restore_session(cwd,old,seed)
cd(cwd);
path(old);
rng(seed);
end
