function result = run_ndi(c)
% RUN_NDI Compare permanent and reversible decisions on the same demand.
if nargin==0, c=ndi_config(); end
old = rng;
restore = onCleanup(@() rng(old)); %#ok<NASGU>
rng(c.seed,'twister');
s = ndi.scenario(c);
[kept,result.search] = ndi.plan(s,c);
allSites = true(size(kept));
result.baseline = ndi.operate(s,c,allSites,false);
result.sleep = ndi.operate(s,c,allSites,true);
result.pruned = ndi.operate(s,c,kept,false);
result.combined = ndi.operate(s,c,kept,true);
result.scenario = s;
result.config = c;
if nargout==0
    fprintf('Generated network   Installed   Min coverage   Min T05 (Mb/s)   Energy (kWh)\n');
    for field = {'baseline','sleep','pruned','combined'}
        a = result.(field{1});
        fprintf('%-18s %7d %14.1f%% %16.2f %14.3f\n',field{1},nnz(a.installed), ...
            100*min([a.period.coverage]),min([a.period.edge])/1e6,sum(a.kWh));
    end
end
end
