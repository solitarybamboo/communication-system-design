function plot_incremental_gain_heatmap(routeResults, pairDefs, cfg, filePath, titleText)
if nargin < 5 || isempty(titleText)
    titleText = "Incremental Gain Heatmap";
end

numPair = size(pairDefs, 1);
snrDb = routeResults(1).snrDb(:).';
heatData = nan(numPair, numel(snrDb));
pairLabels = cell(numPair, 1);

for i = 1:numPair
    leftRoute = pick_route(routeResults, pairDefs{i, 1});
    rightRoute = pick_route(routeResults, pairDefs{i, 2});
    leftBer = max(leftRoute.ber(:).', 1e-8);
    rightBer = max(rightRoute.ber(:).', 1e-8);
    heatData(i, :) = log10(leftBer) - log10(rightBer);
    pairLabels{i} = sprintf("%s->%s", pairDefs{i, 1}, pairDefs{i, 2});
end

fig = figure("Visible", "off", "Color", "w", "Position", [90, 90, 920, 460]);
imagesc(snrDb, 1:numPair, heatData);
axis xy;
colormap(turbo(256));
cb = colorbar;
ylabel(cb, "\Deltalog10(BER)");
xlabel("SNR/dB", "FontWeight", "bold");
ylabel("Step", "FontWeight", "bold");
title(titleText, "FontWeight", "bold");
set(gca, "YTick", 1:numPair, "YTickLabel", pairLabels, ...
    "FontName", cfg.plot.fontName, "LineWidth", 1);
finalize_figure_export(fig, filePath, cfg);
end

function route = pick_route(routeResults, routeLabel)
allLabels = string({routeResults.label});
idx = find(allLabels == string(routeLabel), 1, "first");
if isempty(idx)
    error("plot_incremental_gain_heatmap:MissingRoute", ...
        "Route %s was not found in the provided result set.", char(string(routeLabel)));
end
route = routeResults(idx);
end
