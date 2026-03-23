function thresholdTable = build_threshold_table(routeResults, targets)
numRoute = numel(routeResults);
routeCol = strings(numRoute, 1);

data = zeros(numRoute, numel(targets));
for i = 1:numRoute
    routeCol(i) = string(routeResults(i).label);
    for j = 1:numel(targets)
        data(i, j) = interp_threshold_snr(routeResults(i).snrDb, routeResults(i).ber, targets(j));
    end
end

thresholdTable = table(routeCol, 'VariableNames', {'Route'});
for j = 1:numel(targets)
    thresholdTable.(sprintf("SNR_at_BER_%s", strrep(sprintf("%.0e", targets(j)), "-", "m"))) = data(:, j);
end
end
