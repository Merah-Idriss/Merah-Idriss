function pages = choose_page_indices(N_MC,N_group_pages)
% Include all pages by default, otherwise sample a spread across the run.
if N_group_pages >= N_MC
    pages = 1:N_MC;
else
    pages = unique(round(linspace(1,N_MC,N_group_pages)),'stable');
    missing = N_group_pages-numel(pages);
    if missing > 0
        pool = setdiff(1:N_MC,pages,'stable');
        pages = [pages pool(1:missing)];
    end
end
end
