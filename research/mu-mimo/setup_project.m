function root = setup_project()
% SETUP_PROJECT Add this project's source, experiments, plots and tests.
% The path change lasts for this MATLAB session only.
root = fileparts(mfilename('fullpath'));
folders = {'experiments','src/channel','src/geometry','src/phy','src/queue', ...
    'src/rank','src/power','figures','tests', ...
    'restored/geometry','restored/rank','restored/phy','restored/queue', ...
    'restored/metrics','restored/figures'};
addpath(root);
for q = 1:numel(folders)
    addpath(fullfile(root,folders{q}),'-begin');
end
% A function in the current folder has priority over the search path.
names = {'networkGen','ChannelGen','BuildRankPMF','ComputeStateRatesPerReal', ...
    'SolveActivityFixedPointPerReal','FinalizeRatesPerReal', ...
    'PostProcessThroughputPerReal','ComputePowerConsumptionMRT'};
for q = 1:numel(names)
    source = which(names{q});
    if ~strncmpi(source,[root filesep],length(root)+1)
        error('MUMIMO:Path','Open the project root and rerun setup_project. %s resolves to "%s".', ...
            names{q},source);
    end
end
end
