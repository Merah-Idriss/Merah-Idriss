function yes = canUseParallel(requested)
%CANUSEPARALLEL Optional toolbox; serial path uses exactly the same seeds.
yes=false;
if ~requested, return; end
try
    yes=license('test','Distrib_Computing_Toolbox') && exist('parpool','file')==2;
catch
    yes=false;
end
if ~yes
    warning('BSAP:SerialFallback','Parallel toolbox unavailable; using the serial job loop.');
end
end
