function routeCompare = run_route_compare(frameworkCfg)
if nargin < 1 || isempty(frameworkCfg)
    frameworkCfg = default_experiment_framework_config();
end

routes = get_route_catalog(frameworkCfg, "mainline");
snrReport = auto_select_snr_range(frameworkCfg, routes);
mainSnrDb = refine_snr_grid(snrReport.finalSnrDb, snrReport.coarseResults, frameworkCfg);

routeResults = run_route_case(routes(1), mainSnrDb, frameworkCfg, "fine");
if numel(routes) > 1
    routeResults(numel(routes), 1) = routeResults;
end
for i = 2:numel(routes)
    routeResults(i) = run_route_case(routes(i), mainSnrDb, frameworkCfg, "fine");
end

metricTable = build_route_metric_table(routeResults);
thresholdTable = build_threshold_table(routeResults, frameworkCfg.targets.ber);
runtimeTable = build_runtime_table(routeResults);

routeCompare = struct();
routeCompare.routes = routeResults;
routeCompare.metricTable = metricTable;
routeCompare.thresholdTable = thresholdTable;
routeCompare.runtimeTable = runtimeTable;
routeCompare.snrReport = snrReport;
routeCompare.mainSnrDb = mainSnrDb;

save(fullfile(frameworkCfg.paths.rawDir, "route_compare_results.mat"), "routeCompare");
write_text_file(fullfile(frameworkCfg.paths.auditDir, "snr_selection_report.md"), snrReport.lines);
write_text_file(fullfile(frameworkCfg.paths.auditDir, "route_compare_summary.md"), ...
    build_route_compare_summary(routeResults, thresholdTable, snrReport));
writetable(metricTable, fullfile(frameworkCfg.paths.tableDir, "route_compare_metrics.csv"));
writetable(thresholdTable, fullfile(frameworkCfg.paths.tableDir, "route_compare_thresholds.csv"));
writetable(runtimeTable, fullfile(frameworkCfg.paths.tableDir, "route_compare_runtime.csv"));

plot_ber_curves(routeResults, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "route_compare_ber.png"), "Five-Route BER");
plot_bler_curves(routeResults, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "route_compare_bler.png"), "Five-Route BLER");
plot_route_heatmap(routeResults, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "route_compare_heatmap.png"), ...
    "SNR-Routes-BER Heatmap", "ber");
plot_pareto_tradeoff(routeResults, thresholdTable, frameworkCfg, ...
    fullfile(frameworkCfg.paths.figureDir, "route_compare_pareto.png"), "Performance-Complexity Pareto");
plot_waterfall_gain(thresholdTable, frameworkCfg, ...
    fullfile(frameworkCfg.paths.figureDir, "route_compare_waterfall_gain.png"), "A-to-E Waterfall Gain");
plot_threshold_bar(thresholdTable, frameworkCfg, ...
    fullfile(frameworkCfg.paths.figureDir, "route_compare_threshold_bar.png"));
plot_runtime_bar(runtimeTable, frameworkCfg, ...
    fullfile(frameworkCfg.paths.figureDir, "route_compare_runtime_bar.png"));
plot_zoom_window(routeResults, frameworkCfg, ...
    fullfile(frameworkCfg.paths.figureDir, "route_compare_ber_zoom.png"));
plot_rank_change(routeResults, frameworkCfg, ...
    fullfile(frameworkCfg.paths.figureDir, "route_compare_rank_change.png"));
end

function runtimeTable = build_runtime_table(routeResults)
routeCol = strings(numel(routeResults), 1);
meanRuntime = zeros(numel(routeResults), 1);
meanRuntimePerFrame = zeros(numel(routeResults), 1);
for i = 1:numel(routeResults)
    routeCol(i) = string(routeResults(i).label);
    meanRuntime(i) = mean(routeResults(i).runtimeSec);
    meanRuntimePerFrame(i) = mean(routeResults(i).runtimeSec ./ max(routeResults(i).frames, 1));
end
runtimeTable = table(routeCol, meanRuntime, meanRuntimePerFrame, ...
    'VariableNames', {'Route', 'MeanRuntimeSec', 'MeanRuntimePerFrameSec'});
end

function lines = build_route_compare_summary(routeResults, thresholdTable, snrReport)
lines = {
    "# 主线对比总结"
    ""
    sprintf("- 主范围：`%s` dB", num2str(snrReport.finalSnrDb))
    sprintf("- 细化后范围：`%s` dB", num2str(routeResults(1).snrDb))
    "- 推荐阅读顺序：先看 BER/BLER，再看门限和瀑布图，最后看 Pareto 和局部放大图。"
    ""};

refVar = thresholdTable.Properties.VariableNames{2};
for i = 1:numel(routeResults)
    lines{end + 1} = sprintf("- %s：%s，%s = %.2f dB", ... %#ok<AGROW>
        routeResults(i).label, routeResults(i).name, refVar, thresholdTable.(refVar)(i));
end
end

function plot_threshold_bar(thresholdTable, frameworkCfg, filePath)
targetVars = thresholdTable.Properties.VariableNames(2:end);
fig = figure("Visible", "off", "Color", "w", "Position", [100, 100, 860, 520]);
tiledlayout(1, numel(targetVars), "TileSpacing", "compact", "Padding", "compact");
for k = 1:numel(targetVars)
    nexttile;
    bar(thresholdTable.(targetVars{k}), "FaceColor", [0.24, 0.52, 0.76]);
    grid on;
    title(strrep(targetVars{k}, "_", " "));
    xlabel("Route");
    ylabel("SNR/dB");
    set(gca, "XTick", 1:height(thresholdTable), "XTickLabel", cellstr(thresholdTable.Route), ...
        "FontName", frameworkCfg.plot.fontName, "LineWidth", 1);
end
finalize_figure_export(fig, filePath, frameworkCfg);
end

function plot_runtime_bar(runtimeTable, frameworkCfg, filePath)
fig = figure("Visible", "off", "Color", "w", "Position", [100, 100, 860, 520]);
bar(runtimeTable.MeanRuntimeSec, "FaceColor", [0.30, 0.62, 0.40]);
grid on;
xlabel("Route", "FontWeight", "bold");
ylabel("Mean Runtime / s", "FontWeight", "bold");
title("Five-Route Runtime", "FontWeight", "bold");
set(gca, "XTick", 1:height(runtimeTable), "XTickLabel", cellstr(runtimeTable.Route), ...
    "FontName", frameworkCfg.plot.fontName, "LineWidth", 1);
finalize_figure_export(fig, filePath, frameworkCfg);
end

function plot_zoom_window(routeResults, frameworkCfg, filePath)
thresholds = nan(numel(routeResults), 1);
for i = 1:numel(routeResults)
    thresholds(i) = interp_threshold_snr(routeResults(i).snrDb, routeResults(i).ber, frameworkCfg.targets.ber(1));
end
thresholds = thresholds(isfinite(thresholds));
if isempty(thresholds)
    xLimits = [min(routeResults(1).snrDb), max(routeResults(1).snrDb)];
else
    xLimits = [floor(min(thresholds) - 2), ceil(max(thresholds) + 2)];
end

fig = figure("Visible", "off", "Color", "w", "Position", frameworkCfg.plot.figurePosition);
hold on;
for i = 1:numel(routeResults)
    semilogy(routeResults(i).snrDb, max(routeResults(i).ber, 1e-8), "-o", ...
        "LineWidth", frameworkCfg.plot.lineWidth, ...
        "MarkerSize", frameworkCfg.plot.markerSize, ...
        "Color", frameworkCfg.plot.colors(i, :), ...
        "MarkerFaceColor", frameworkCfg.plot.colors(i, :), ...
        "DisplayName", routeResults(i).label);
end
grid on;
grid minor;
xlabel("SNR/dB");
ylabel("BER");
title("Critical BER Zoom");
xlim(xLimits);
legend("Location", "southwest");
set(gca, "YScale", "log", "FontName", frameworkCfg.plot.fontName, "LineWidth", 1);
finalize_figure_export(fig, filePath, frameworkCfg);
end

function plot_rank_change(routeResults, frameworkCfg, filePath)
numRoute = numel(routeResults);
snrDb = routeResults(1).snrDb(:).';
rankData = zeros(numRoute, numel(snrDb));
berStack = zeros(numRoute, numel(snrDb));
for i = 1:numRoute
    berStack(i, :) = routeResults(i).ber(:).';
end
for j = 1:numel(snrDb)
    [~, order] = sort(berStack(:, j), "ascend");
    rankData(order, j) = 1:numRoute;
end

fig = figure("Visible", "off", "Color", "w", "Position", [100, 100, 900, 520]);
hold on;
for i = 1:numRoute
    plot(snrDb, rankData(i, :), "-o", "LineWidth", frameworkCfg.plot.lineWidth, ...
        "Color", frameworkCfg.plot.colors(i, :), "MarkerFaceColor", frameworkCfg.plot.colors(i, :), ...
        "DisplayName", routeResults(i).label);
end
grid on;
xlabel("SNR/dB");
ylabel("Rank");
title("Rank Change");
set(gca, "YDir", "reverse", "YTick", 1:numRoute, "FontName", frameworkCfg.plot.fontName, "LineWidth", 1);
legend("Location", "eastoutside");
finalize_figure_export(fig, filePath, frameworkCfg);
end
