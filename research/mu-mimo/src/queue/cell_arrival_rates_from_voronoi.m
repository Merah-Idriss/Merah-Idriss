function lambda_x = cell_arrival_rates_from_voronoi(Vinner, lambda_d, N_BS)
%CELL_ARRIVAL_RATES_FROM_VORONOI Convert cell areas and spatial flow intensity to arrivals per second.
area_x = zeros(N_BS,1);

for b = 1:N_BS
    ids = Vinner.C{b};
    if isempty(ids) || numel(ids) < 3 || any(isnan(ids))
        area_x(b) = 0;
    else
        poly = Vinner.V(ids, :);
        area_x(b) = polyarea(poly(:,1), poly(:,2));
    end
end

lambda_x = lambda_d * area_x;
end
