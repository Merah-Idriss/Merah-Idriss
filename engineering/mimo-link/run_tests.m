function run_tests()
%RUN_TESTS Run deterministic unit checks and independent analytical BER checks.
    oldPath = path; oldRng = rng;
    restorePath = onCleanup(@() path(oldPath)); %#ok<NASGU>
    restoreRng = onCleanup(@() rng(oldRng)); %#ok<NASGU>
    addpath(fullfile(fileparts(mfilename('fullpath')),'tests'));
    rng(792,'twister');
    test_chain();
    test_mimo();
    test_ber();
    fprintf('All checks passed.\n');
end
