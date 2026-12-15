function ready = check_project()
% CHECK_PROJECT Run the two small numerical tests and check production dependencies.
root = setup_project();
fprintf('MU-MIMO PHY-MAC project\n%s\n',root);
test_unpooled();
test_metrics();
% A unit square split at x = 1/2 has two equal cells.
[~,a] = bsapVoronoiCells([.25 .5;.75 .5],[0 1 0 1]);
assert(all(abs(a-.5)<1e-12));
required = {'poissrnd','polyshape','table','writetable'};
missing = {};
for j=1:numel(required)
    if isempty(which(required{j}))
        missing{end+1} = required{j}; %#ok<AGROW>
    end
end
ready = isempty(missing);
if ready
    fprintf('MATLAB functions for random networks and tables are on the path.\n');
else
    warning('MUMIMO:Dependency','Missing functions for full runs: %s.',strjoin(missing,', '));
end
if exist('gcp','file')==2 && license('test','Distrib_Computing_Toolbox')
    fprintf('Parallel pool support detected. The tests used serial execution.\n');
else
    fprintf('The experiments will use serial execution.\n');
end
end
