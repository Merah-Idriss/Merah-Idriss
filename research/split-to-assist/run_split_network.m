function result = run_split_network(p)
%RUN_SPLIT_NETWORK Solve load-coupled BS and I-TRP queues on generated layouts.
%   result = run_split_network() runs the example in split_config.
%   result = run_split_network(p) uses modified parameters. Only temporary
%   channel files and per-job summaries are written. The return value keeps
%   the aggregate CDFs, file rates, convergence flags and configuration.

    if nargin == 0
        p = split_config();
    end
    here = fileparts(mfilename('fullpath'));
    oldPath = path;
    oldRng = rng;
    restore = onCleanup(@() restoreSession(oldPath, oldRng)); %#ok<NASGU>
    addpath(fullfile(here, 'simulator'));
    rng(p.seed, 'twister');

    % Each invocation owns a fresh scratch directory, including parallel jobs.
    scratch = tempname;
    [ok, message] = mkdir(scratch);
    if ~ok, error('BSAP:TemporaryDirectory', '%s', message); end
    removeScratch = onCleanup(@() rmdir(scratch, 's')); %#ok<NASGU>
    p.save.directory = scratch;
    p.metrics.storeRawRates = true;
    validateParams(p);
    cases = makeConfigurations(p);

    % The split sweep reuses the same deployments, users and channel draws.
    [networks, jobs] = buildSimulationJobs(p);
    prepareChannelCaches(networks, jobs, p);
    manifest = runEquilibria(networks, jobs, p, cases);
    result = ComputeTargets(manifest, p, cases);
    result.params.save.directory = '';
    result.beta = [cases.omega].';
    result.exactEdgeMbps = exactCellEdge(manifest, p, cases);

    for d = 1:numel(result.density)
        row = result.density(d);
        fprintf('Layout set %d: %d/%d configurations converged and stable.\n', ...
                d, nnz(row.converged & row.feasible), numel(cases));
    end
end

function restoreSession(previous, state)
    path(previous);
    rng(state);
end
