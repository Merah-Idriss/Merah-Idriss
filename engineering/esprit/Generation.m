%GENERATION Reproduce the original 13-point, three-source ESPRIT experiment.
%   Run this script from the project root. For a faster preview, set
%   cfg.numTrials = 25 before calling esprit.runStudy.
%   The results remain in the workspace. No figures or variables are cleared.

cfg = esprit.config();
results = esprit.runStudy(cfg);
esprit.plotResults(results);
