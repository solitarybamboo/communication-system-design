function plot_route_heatmap(routeResults, cfg, filePath, titleText, metricField)
if nargin < 5 || isempty(metricField)
    metricField = "ber";
end

numRoute = numel(routeResults);
snrDb = routeResults(1).snrDb(:).';
heatData = zeros(numRoute, numel(snrDb));
for i = 1:numRoute
    metricVals = routeResults(i).(metricField);
    heatData(i, :) = log10(max(metricVals(:).', 1e-8));
end

fig = figure("Visible", "off", "Color", "w", "Position", cfg.plot.heatmapFigurePosition);
imagesc(snrDb, 1:numRoute, heatData);
axis xy;
colormap(turbo(256));
colorbar;
xlabel("SNR/dB", "FontWeight", "bold");
ylabel("路线", "FontWeight", "bold");
title(titleText, "FontWeight", "bold");
set(gca, "YTick", 1:numRoute, "YTickLabel", {routeResults.label}, ...
    "FontName", cfg.plot.fontName, "LineWidth", 1);
finalize_figure_export(fig, filePath, cfg);
end
