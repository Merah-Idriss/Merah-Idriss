function run_portfolio()
%RUN_PORTFOLIO Run deterministic checks in isolated project folders.
%   From the repository root, addpath('checks') and run run_portfolio.
%   No full-size sweeps are launched. Functions named main stay off the path.
    here = fileparts(mfilename('fullpath'));
    base = fileparts(here);
    previousPath = path; previousDir = pwd; previousRng = rng;
    cleanup = onCleanup(@() restore(previousPath,previousDir,previousRng)); %#ok<NASGU>
    cd(fullfile(base,'research','ran-pruning')); test_load();
    cd(fullfile(base,'research','split-to-assist')); split_demo(false);
    cd(fullfile(base,'engineering','predistortion')); test_dpd();
    cd(fullfile(base,'engineering','mimo-link')); run_tests();
    cd(fullfile(base,'engineering','spatial-consistency')); mobile_channel(false);
    cd(fullfile(base,'engineering','metasurface')); localize(false);
    cd(fullfile(base,'engineering','dipole')); dipole_mom(25,false);
    cd(fullfile(base,'engineering','rician-estimation'));
    k=estimate_k(false);
    assert(all(k.negativeFraction>=0 & k.negativeFraction<=1));
    cd(fullfile(base,'teaching','digital-communications')); matched_filter_lab(false);
    cd(fullfile(base,'teaching','lora')); aloha_lab(false);
    cd(fullfile(base,'research','mu-mimo')); check_project();
    fprintf('Small examples and numerical checks completed.\n');
end

function restore(p,d,s)
    cd(d); path(p); rng(s);
end
