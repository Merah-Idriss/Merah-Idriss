function test_matlab_io(makePlots)
% TEST_MATLAB_IO Native MATLAB geometry and file round trip. No production run.
% Pass true to exercise graphics export. Output goes to a new temporary directory.
if nargin<1, makePlots = false; end
previous = rng;
restore = onCleanup(@() rng(previous)); %#ok<NASGU>
rng(12345);
lambda = 4.93e-6;
[U,V,bs,allSites,Ve,mask,S] = networkGen(lambda,1e-4,1200,2,1.5,50, ...
    1/sqrt(lambda),'GuardFactor',1.5,'SampleUEOnPadded',true, ...
    'ReturnOnlyUEInsideUnion',true);
B = size(bs,2);
assert(B>0 && B==nnz(mask) && size(allSites,2)==numel(mask));
assert(B==numel(V.C) && S>0 && S<=1200^2+1e-6);
[ratio,~,areas] = corrfactor(Ve,V);
assert(all(isfinite(ratio)) && all(ratio>=1-1e-8));
assert(abs(sum(areas)-S)<1e-6*S);
for j = 1:2
    pts = U(:,isfinite(U(1,:,j)),j);
    assert(all(isinterior(V.Union,pts(1,:),pts(2,:))));
end
tmp = tempname;
mkdir(tmp);
s = struct('BS_locs',bs,'epsilon_vec',[0 .4 1],'EE_active_MbitJ',[1 2 1.5], ...
    'sumREffActiveStable_Mbps',[4 6 5],'meanCoverageUserStable',[.96 .9 .81], ...
    'meanTpStable_Mbps',[8 10 9]);
T = export_globecom_final_metrics(s,tmp);
assert(isequal(T.sum_Reff_active_stable_Mbps,B*[4;6;5]));
assert(isequal(T.mean_Pcov_user_stable,s.meanCoverageUserStable(:)));
assert(isequal(T.sum_Cbar_stable_Mbps,B*[8;10;9]));
payload = load(fullfile(tmp,'globecom_final_metrics.mat'));
assert(isequaln(T,payload.T));
csv = readtable(fullfile(tmp,'globecom_final_metrics.csv'));
assert(isequal(T.Properties.VariableNames,csv.Properties.VariableNames));
assert(max(max(abs(T{:,:}-csv{:,:})))<1e-10);
if makePlots
    figs = plot_globecom_final_metrics_from_file(fullfile(tmp,'globecom_final_metrics.csv'),tmp);
    close(figs);
    grid = struct('M_V_vec',[2 4 6],'M_H_vec',[2 2 4],'epsilon_vec',[0 .4 1], ...
        'EE_mat',[1 1.1 .9;1.4 1.6 1.3;1.1 1.5 1.4]);
    [D,figs] = plot_EE_surface_from_VM_data(grid,'EE_mat',tmp);
    assert(D.bestEpsilon==.4 && D.bestMidx==2);
    assert(numel(dir(fullfile(tmp,'*.pdf')))==5);
    close(figs);
end
fprintf('PASS  MATLAB geometry and round trip. Fixture files are in %s\n',tmp);
end
