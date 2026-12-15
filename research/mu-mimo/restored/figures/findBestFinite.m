function [bestEE,bestMidx,bestEpsIdx] = findBestFinite(EE)
% Rows are antenna configurations. Columns are sampled thresholds.
if isempty(EE) || ~any(isfinite(EE(:)))
    bestEE = NaN;
    bestMidx = NaN;
    bestEpsIdx = NaN;
    return;
end
EE(~isfinite(EE)) = -Inf;
[bestEE,idx] = max(EE(:));
[bestMidx,bestEpsIdx] = ind2sub(size(EE),idx);
end
