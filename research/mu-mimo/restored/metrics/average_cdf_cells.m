function avg = average_cdf_cells(curves)
% Each nonempty realization contributes once on a common abscissa.
valid = curves(~cellfun(@isempty,curves));
avg = [];
if isempty(valid), return; end
avg = valid{1};
for r = 2:numel(valid)
    avg(:,2) = avg(:,2)+valid{r}(:,2);
end
avg(:,2) = enforce_cdf(avg(:,2)/numel(valid));
end
