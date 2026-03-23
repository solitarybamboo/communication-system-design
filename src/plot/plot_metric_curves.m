function plot_metric_curves(routeResults, cfg, filePath, titleText, yLabelText, fieldName)
if isempty(routeResults)
    error('plot_metric_curves:EmptyInput', 'No route result was provided for plot "%s".', char(titleText));
end

snrLens = arrayfun(@(s) numel(s.snrDb), routeResults);
if any(snrLens == 0)
    error('plot_metric_curves:EmptySnr', 'At least one route has an empty SNR grid for plot "%s".', char(titleText));
end

fig = figure("Visible", "off", "Color", "w", "Position", cfg.plot.figurePosition);
hold on;

for i = 1:numel(routeResults)
    y = routeResults(i).(fieldName);
    y = max(y, 1e-8);
    semilogy(routeResults(i).snrDb, y, "-o", ...
        "LineWidth", cfg.plot.lineWidth, ...
        "MarkerSize", cfg.plot.markerSize, ...
        "Color", cfg.plot.colors(i, :), ...
        "MarkerFaceColor", cfg.plot.colors(i, :), ...
        "DisplayName", routeResults(i).label);
end

grid on;
grid minor;
xlabel("SNR/dB", "FontWeight", "bold");
ylabel(yLabelText, "FontWeight", "bold");
title(titleText, "FontWeight", "bold");
legend("Location", "southwest");
set(gca, "YScale", "log", "FontName", cfg.plot.fontName, "LineWidth", 1);
xlim([min(routeResults(1).snrDb), max(routeResults(1).snrDb)]);
finalize_figure_export(fig, filePath, cfg);
end
