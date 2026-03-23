function plot_pareto_tradeoff(routeResults, thresholdTable, cfg, filePath, titleText)
runtimeVals = arrayfun(@(s) mean(s.runtimeSec), routeResults);
targetVars = thresholdTable.Properties.VariableNames(2:end);
if isempty(targetVars)
    return;
end
thresholdVals = thresholdTable.(targetVars{1});

fig = figure("Visible", "off", "Color", "w", "Position", [100, 100, 860, 520]);
hold on;
for i = 1:numel(routeResults)
    scatter(runtimeVals(i), thresholdVals(i), 90, cfg.plot.colors(i, :), "filled", ...
        "DisplayName", routeResults(i).label);
end
grid on;
xlabel("平均运行时间/s", "FontWeight", "bold");
ylabel("SNR@BER=1e-2 / dB", "FontWeight", "bold");
title(titleText, "FontWeight", "bold");
legend("Location", "best");
set(gca, "FontName", cfg.plot.fontName, "LineWidth", 1);
finalize_figure_export(fig, filePath, cfg);
end
