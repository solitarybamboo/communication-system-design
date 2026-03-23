function metricTable = build_route_metric_table(routeResults)
rows = sum(arrayfun(@(s) numel(s.snrDb), routeResults));
routeCol = strings(rows, 1);
snrCol = zeros(rows, 1);
berCol = zeros(rows, 1);
blerCol = zeros(rows, 1);
nmseCol = zeros(rows, 1);
runtimeCol = zeros(rows, 1);
framesCol = zeros(rows, 1);

idx = 0;
for i = 1:numel(routeResults)
    for j = 1:numel(routeResults(i).snrDb)
        idx = idx + 1;
        routeCol(idx) = string(routeResults(i).label);
        snrCol(idx) = routeResults(i).snrDb(j);
        berCol(idx) = routeResults(i).ber(j);
        blerCol(idx) = routeResults(i).bler(j);
        nmseCol(idx) = routeResults(i).nmse(j);
        runtimeCol(idx) = routeResults(i).runtimeSec(j);
        framesCol(idx) = routeResults(i).frames(j);
    end
end

metricTable = table(routeCol, snrCol, berCol, blerCol, nmseCol, runtimeCol, framesCol, ...
    'VariableNames', {'Route', 'SNR_dB', 'BER', 'BLER', 'NMSE', 'RuntimeSec', 'Frames'});
end
