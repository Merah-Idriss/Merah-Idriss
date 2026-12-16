function tests_tight_file_rate
links.ue=[1;1];links.fraction=[.5;.5];links.toUE=sparse([1 1],[1 2],1,1,2);
a=fileRateMetrics(links,[80;80],1,[100;100]);
assert(abs(a.tightLower-400/3)<1e-10);
a=fileRateMetrics(links,[100;100],1,[100;100]);assert(abs(a.tightLower-200)<1e-10);
for w=[0 1]
 links.fraction=[w;1-w];a=fileRateMetrics(links,[80;80],1,[100;100]);assert(abs(a.tightLower-80)<1e-10);
end
fprintf('tests_tight_file_rate passed.\n');
end
