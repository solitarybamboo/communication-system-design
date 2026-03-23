function plot_waterfall_gain(thresholdTable, cfg, filePath, titleText)
targetVars = thresholdTable.Properties.VariableNames(2:end);
if isempty(targetVars)
    return;
end

refVar = targetVars{1};
snrVals = thresholdTable.(refVar);
gainVals = nan(numel(snrVals) - 1, 1);
labels = strings(numel(gainVals), 1);
for i = 1:numel(gainVals)
    gainVals(i) = snrVals(i) - snrVals(i + 1);
    labels(i) = sprintf("%s→%s", thresholdTable.Route(i), thresholdTable.Route(i + 1));
end

fig = figure("Visible", "off", "Color", "w", "Position", [100, 100, 860, 520]);
bar(gainVals, "FaceColor", [0.20, 0.45, 0.75]);
grid on;
xlabel("演进步骤", "FontWeight", "bold");
ylabel("增益/dB", "FontWeight", "bold");
title(titleText, "FontWeight", "bold");
set(gca, "XTick", 1:numel(gainVals), "XTickLabel", labels, ...
    "FontName", cfg.plot.fontName, "LineWidth", 1);
finalize_figure_export(fig, filePath, cfg);
end
