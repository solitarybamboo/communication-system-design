function plot_nmse_ber_link(routeResults, cfg, filePath, titleText)
if nargin < 4 || isempty(titleText)
    titleText = "NMSE-BER Link";
end

fig = figure("Visible", "off", "Color", "w", "Position", [90, 90, 900, 520]);
hold on;

for i = 1:numel(routeResults)
    nmseVals = max(routeResults(i).nmse(:).', 1e-8);
    berVals = max(routeResults(i).ber(:).', 1e-8);
    loglog(nmseVals, berVals, "-o", ...
        "LineWidth", cfg.plot.lineWidth, ...
        "MarkerSize", cfg.plot.markerSize, ...
        "Color", cfg.plot.colors(i, :), ...
        "MarkerFaceColor", cfg.plot.colors(i, :), ...
        "DisplayName", routeResults(i).label);
end

grid on;
grid minor;
xlabel("NMSE", "FontWeight", "bold");
ylabel("BER", "FontWeight", "bold");
title(titleText, "FontWeight", "bold");
legend("Location", "best");
set(gca, "FontName", cfg.plot.fontName, "LineWidth", 1);
finalize_figure_export(fig, filePath, cfg);
end
