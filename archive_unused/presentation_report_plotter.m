function varargout = presentation_report_plotter(action, varargin)
action = lower(string(action));

switch action
    case "plot_group"
        ctx = varargin{1};
        groupData = varargin{2};
        plotNames = prp_group_plot_names(groupData.name);
        for i = 1:numel(plotNames)
            prp_plot_item(ctx, plotNames{i}, groupData);
        end
    case "plot_item"
        ctx = varargin{1};
        plotName = varargin{2};
        dataBundle = varargin{3};
        groupFields = fieldnames(dataBundle);
        groupData = dataBundle.(groupFields{1});
        prp_plot_item(ctx, plotName, groupData);
    case "write_summary"
        ctx = varargin{1};
        outputs = varargin{2};
        prp_write_summary(ctx, outputs);
    case "write_guide"
        ctx = varargin{1};
        outputs = varargin{2};
        prp_write_guide(ctx, outputs);
    otherwise
        error("Unsupported plotter action: %s", action);
end

if nargout > 0
    varargout{1} = true;
end
end

function plotNames = prp_group_plot_names(groupName)
switch lower(groupName)
    case "stage_evolution"
        plotNames = { ...
            "stage_ber_waterfall", ...
            "stage_gain_bar", ...
            "module_lollipop", ...
            "stage_waterfall_gain"};
    case "coding_compare"
        plotNames = {"coding_ber_curve", "coding_bler_curve"};
    case "detector_compare"
        plotNames = {"detector_ber_curve", "detector_bler_curve", "detector_dumbbell", "detector_constellation_panel"};
    case "channel_est_compare"
        plotNames = {"estimation_nmse_curve", "estimation_ber_curve", "estimation_bler_curve", "estimation_nmse_dumbbell", "channel_heatmap_panel"};
    case "complexity_tradeoff"
        plotNames = {"complexity_scatter", "complexity_runtime_bar", "complexity_butterfly", "complexity_3d_scatter"};
    case "robustness_3d"
        plotNames = {"robustness_nmse_surface", "robustness_nmse_heatmap", "robustness_ber_surface", "robustness_ber_heatmap"};
    otherwise
        error("Unsupported group for plotting: %s", groupName);
end
end

function prp_plot_item(ctx, plotName, groupData)
switch lower(plotName)
    case "stage_ber_waterfall"
        prp_plot_stage_ber_waterfall(ctx, groupData);
    case "coding_ber_curve"
        prp_plot_metric_curve(ctx, groupData.snrVec, groupData.berMatrix, prp_case_labels(groupData.cases), ...
            "Coding Chain BER Comparison", "BER", plotName, true);
    case "coding_bler_curve"
        prp_plot_metric_curve(ctx, groupData.snrVec, groupData.blerMatrix, prp_case_labels(groupData.cases), ...
            "Coding Chain BLER Comparison", "BLER", plotName, true);
    case "detector_ber_curve"
        prp_plot_metric_curve(ctx, groupData.snrVec, groupData.berMatrix, prp_case_labels(groupData.cases), ...
            "Detector BER Comparison", "BER", plotName, true);
    case "detector_bler_curve"
        prp_plot_metric_curve(ctx, groupData.snrVec, groupData.blerMatrix, prp_case_labels(groupData.cases), ...
            "Detector BLER Comparison", "BLER", plotName, true);
    case "estimation_nmse_curve"
        prp_plot_metric_curve(ctx, groupData.snrVec, groupData.nmseMatrix, prp_case_labels(groupData.cases), ...
            "Channel Estimation NMSE Comparison", "NMSE", plotName, true);
    case "estimation_ber_curve"
        prp_plot_metric_curve(ctx, groupData.snrVec, groupData.berMatrix, prp_case_labels(groupData.cases), ...
            "Channel Estimation BER Comparison", "BER", plotName, true);
    case "estimation_bler_curve"
        prp_plot_metric_curve(ctx, groupData.snrVec, groupData.blerMatrix, prp_case_labels(groupData.cases), ...
            "Channel Estimation BLER Comparison", "BLER", plotName, true);
    case "stage_gain_bar"
        prp_plot_stage_gain_bar(ctx, groupData);
    case "module_lollipop"
        prp_plot_module_lollipop(ctx, groupData);
    case "stage_waterfall_gain"
        prp_plot_stage_waterfall_gain(ctx, groupData);
    case "detector_dumbbell"
        prp_plot_detector_dumbbell(ctx, groupData);
    case "detector_constellation_panel"
        prp_plot_constellation_panel(ctx, groupData.snapshot);
    case "channel_heatmap_panel"
        prp_plot_channel_heatmap_panel(ctx, groupData.snapshot);
    case "estimation_nmse_dumbbell"
        prp_plot_estimation_nmse_dumbbell(ctx, groupData);
    case "complexity_scatter"
        prp_plot_complexity_scatter(ctx, groupData);
    case "complexity_runtime_bar"
        prp_plot_complexity_runtime_bar(ctx, groupData);
    case "complexity_butterfly"
        prp_plot_complexity_butterfly(ctx, groupData);
    case "complexity_3d_scatter"
        prp_plot_complexity_3d_scatter(ctx, groupData);
    case "robustness_nmse_surface"
        prp_plot_robustness_surface(ctx, groupData.pilotSurfaceTable, "PilotDensity", "NMSE", ...
            "NMSE vs SNR vs Pilot Density", plotName);
    case "robustness_nmse_heatmap"
        prp_plot_robustness_heatmap(ctx, groupData.pilotSurfaceTable, "PilotDensity", "NMSE", ...
            "NMSE Heatmap vs SNR and Pilot Density", plotName, true);
    case "robustness_ber_surface"
        prp_plot_robustness_surface(ctx, groupData.speedSurfaceTable, "NormalizedDoppler", "BER", ...
            "BER vs SNR vs Normalized Doppler", plotName);
    case "robustness_ber_heatmap"
        prp_plot_robustness_heatmap(ctx, groupData.speedSurfaceTable, "NormalizedDoppler", "BER", ...
            "BER Heatmap vs SNR and Normalized Doppler", plotName, true);
    otherwise
        error("Unsupported plot name: %s", plotName);
end
end

function labels = prp_case_labels(cases)
labels = cell(1, numel(cases));
for i = 1:numel(cases)
    labels{i} = char(cases(i).label);
end
end

function fig = prp_figure(ctx)
fig = figure("Visible", "off", "Color", ctx.theme.bg, "Position", ctx.figureSize);
end

function prp_style_axes(ax, ctx)
set(ax, "FontName", ctx.fontName, "FontSize", 11, "LineWidth", 1.0, ...
    "Box", "on", "Layer", "top", "GridAlpha", 0.18, "MinorGridAlpha", 0.12);
grid(ax, "on");
end

function color = prp_color(ctx, idx)
palette = ctx.theme.palette;
color = palette(mod(idx - 1, size(palette, 1)) + 1, :);
end

function prp_export(fig, ctx, plotName, groupName)
pngPath = fullfile(ctx.figureDir, plotName + ".png");
pdfPath = fullfile(ctx.figureDir, plotName + ".pdf");

if exist("exportgraphics", "file") == 2
    exportgraphics(fig, pngPath, "Resolution", 320);
    exportgraphics(fig, pdfPath, "ContentType", "vector");
else
    saveas(fig, pngPath);
    print(fig, pdfPath, "-dpdf", "-bestfit");
end

prp_record_figure(ctx, plotName, groupName, pngPath, pdfPath);
close(fig);
end

function prp_record_figure(ctx, plotName, groupName, pngPath, pdfPath)
if ~exist(ctx.figureIndexPath, "file")
    fid = fopen(ctx.figureIndexPath, "w");
    if fid >= 0
        cleaner = onCleanup(@() fclose(fid)); %#ok<NASGU>
        fprintf(fid, "PlotName,GroupName,PNG,PDF\n");
    end
end

fid = fopen(ctx.figureIndexPath, "a");
if fid < 0
    return;
end
cleaner = onCleanup(@() fclose(fid)); %#ok<NASGU>
fprintf(fid, '"%s","%s","%s","%s"\n', char(string(plotName)), char(string(groupName)), char(string(pngPath)), char(string(pdfPath)));
end

function prp_plot_metric_curve(ctx, snrVec, metricMatrix, labels, titleText, yLabel, plotName, logY)
fig = prp_figure(ctx);
ax = axes(fig);
hold(ax, "on");

markers = {"o", "s", "^", "d", "v", "p", "h", "x"};
for i = 1:numel(labels)
    plotData = max(metricMatrix(i, :), 1e-6);
    if logY
        semilogy(ax, snrVec, plotData, "LineWidth", ctx.theme.lineWidth, ...
            "Color", prp_color(ctx, i), ...
            "Marker", markers{mod(i - 1, numel(markers)) + 1}, ...
            "MarkerSize", ctx.theme.markerSize, ...
            "DisplayName", labels{i});
    else
        plot(ax, snrVec, plotData, "LineWidth", ctx.theme.lineWidth, ...
            "Color", prp_color(ctx, i), ...
            "Marker", markers{mod(i - 1, numel(markers)) + 1}, ...
            "MarkerSize", ctx.theme.markerSize, ...
            "DisplayName", labels{i});
    end
end

xlabel(ax, "SNR (dB)", "FontName", ctx.fontName, "FontWeight", "bold");
ylabel(ax, yLabel, "FontName", ctx.fontName, "FontWeight", "bold");
title(ax, titleText, "FontName", ctx.fontName, "FontWeight", "bold");
legend(ax, "Location", "southwest", "FontName", ctx.fontName, "NumColumns", min(2, numel(labels)));
prp_style_axes(ax, ctx);
if logY
    set(ax, "YScale", "log");
    ylim(ax, [1e-6 1]);
end

if contains(lower(plotName), "coding_")
    xlim(ax, [min(snrVec) - 0.5, max(snrVec) + 3.0]);
elseif contains(lower(plotName), "detector_")
    xlim(ax, [min(snrVec) - 0.5, max(snrVec) + 0.5]);
end

prp_export(fig, ctx, plotName, prp_group_name_from_plot(plotName));
end

function groupName = prp_group_name_from_plot(plotName)
switch lower(plotName)
    case {"stage_ber_waterfall", "stage_gain_bar", "module_lollipop", "stage_waterfall_gain"}
        groupName = "stage_evolution";
    case {"coding_ber_curve", "coding_bler_curve"}
        groupName = "coding_compare";
    case {"detector_ber_curve", "detector_bler_curve", "detector_dumbbell", "detector_constellation_panel"}
        groupName = "detector_compare";
    case {"estimation_nmse_curve", "estimation_ber_curve", "estimation_bler_curve", "estimation_nmse_dumbbell", "channel_heatmap_panel"}
        groupName = "channel_est_compare";
    case {"complexity_scatter", "complexity_runtime_bar", "complexity_butterfly", "complexity_3d_scatter"}
        groupName = "complexity_tradeoff";
    otherwise
        groupName = "robustness_3d";
end
end

function prp_plot_stage_ber_waterfall(ctx, groupData)
fig = prp_figure(ctx);
ax = axes(fig);
hold(ax, "on");

labels = prp_case_labels(groupData.cases);
markers = {"o", "s", "^", "d", "v", "p", "h", "x"};
lineWidths = [1.6 1.8 2.0 2.2 2.6];
thresholdTable = groupData.summaryTables.thresholds;
[targetBer, ~] = prp_select_preferred_target(groupData.summaryTables.stage_gains);

for i = 1:numel(labels)
    plotData = max(groupData.berMatrix(i, :), 1e-6);
    semilogy(ax, groupData.snrVec, plotData, "LineWidth", lineWidths(min(i, numel(lineWidths))), ...
        "Color", prp_color(ctx, i), ...
        "Marker", markers{mod(i - 1, numel(markers)) + 1}, ...
        "MarkerSize", ctx.theme.markerSize, ...
        "DisplayName", labels{i});

    mask = thresholdTable.CaseLabel == string(labels{i}) & thresholdTable.TargetBER == targetBer;
    if any(mask)
        xVal = thresholdTable.RequiredSNR_dB(find(mask, 1, "first"));
        if isfinite(xVal)
            scatter(ax, xVal, targetBer, 64, prp_color(ctx, i), "filled", ...
                "MarkerEdgeColor", [1 1 1], "LineWidth", 0.8, "HandleVisibility", "off");
            text(xVal + 0.18, targetBer * (1 + 0.16 * mod(i - 1, 2)), sprintf("S%d", i), ...
                "Parent", ax, "FontName", ctx.fontName, "FontSize", 9, ...
                "Color", prp_color(ctx, i), "FontWeight", "bold");
        end
    end
end

hRef = yline(ax, targetBer, "--", sprintf("Target BER = %.0e", targetBer), ...
    "Color", ctx.theme.lightGray, "FontName", ctx.fontName, "LabelHorizontalAlignment", "left");
if isprop(hRef, "HandleVisibility")
    hRef.HandleVisibility = "off";
end
if isprop(hRef, "Annotation") && isprop(hRef.Annotation, "LegendInformation")
    hRef.Annotation.LegendInformation.IconDisplayStyle = "off";
end
xlabel(ax, "SNR (dB)", "FontName", ctx.fontName, "FontWeight", "bold");
ylabel(ax, "BER", "FontName", ctx.fontName, "FontWeight", "bold");
title(ax, "Stage Evolution BER Waterfall", "FontName", ctx.fontName, "FontWeight", "bold");
legend(ax, "Location", "southwest", "FontName", ctx.fontName, "NumColumns", 1);
prp_style_axes(ax, ctx);
set(ax, "YScale", "log");
ylim(ax, [1e-6 1]);
xlim(ax, [min(groupData.snrVec) - 0.5, max(groupData.snrVec) + 1.2]);

prp_export(fig, ctx, "stage_ber_waterfall", "stage_evolution");
end

function prp_plot_stage_gain_bar(ctx, groupData)
gainTable = groupData.summaryTables.stage_gains;
[targetBer, targetTable] = prp_select_preferred_target(gainTable);
stageProfile = groupData.summaryTables.stage_profile;
stageLabels = stageProfile.CaseLabel;
baselineGains = zeros(height(stageProfile), 1);
for i = 2:height(stageProfile)
    mask = targetTable.ToStage == stageLabels(i);
    if any(mask)
        baselineGains(i) = targetTable.BaselineGain_dB(mask);
    end
end

stageLabels = stageLabels(2:end);
baselineGains = baselineGains(2:end);

fig = prp_figure(ctx);
ax = axes(fig);
hold(ax, "on");
for i = 1:numel(stageLabels)
    barh(ax, i, baselineGains(i), "FaceColor", prp_color(ctx, i + 1), ...
        "BarWidth", 0.62, "EdgeColor", "none");
end
yticks(ax, 1:numel(stageLabels));
yticklabels(ax, cellstr(stageLabels));
xlabel(ax, "Gain over Stage 1 (dB)", "FontName", ctx.fontName, "FontWeight", "bold");
title(ax, sprintf("Overall Stage Gain vs Baseline @ BER = %.0e", targetBer), "FontName", ctx.fontName, "FontWeight", "bold");
prp_style_axes(ax, ctx);
xlim(ax, [0 max(baselineGains) * 1.22]);

for i = 1:numel(stageLabels)
    text(baselineGains(i), i, sprintf("  %.2f dB", baselineGains(i)), ...
        "Parent", ax, "HorizontalAlignment", "left", "VerticalAlignment", "middle", ...
        "FontName", ctx.fontName, "FontSize", 9);
end

prp_export(fig, ctx, "stage_gain_bar", "stage_evolution");
end

function prp_plot_module_lollipop(ctx, groupData)
gainTable = groupData.summaryTables.stage_gains;
[targetBer, targetTable] = prp_select_preferred_target(gainTable);
shortNames = ["Coding", "Soft", "Chain", "Final"];
values = targetTable.AdjacentGain_dB;
fig = prp_figure(ctx);
ax = axes(fig);
hold(ax, "on");

for i = 1:numel(values)
    line(ax, [0 values(i)], [i i], "Color", [0.58 0.58 0.58], "LineWidth", 2.6);
    scatter(ax, values(i), i, 95, prp_color(ctx, i), "filled");
    text(values(i), i, sprintf("  %.2f dB", values(i)), "Parent", ax, ...
        "HorizontalAlignment", "left", "VerticalAlignment", "middle", ...
        "FontName", ctx.fontName, "FontSize", 9);
end

yticks(ax, 1:numel(values));
yticklabels(ax, cellstr(shortNames));
xlabel(ax, "Adjacent gain (dB)", "FontName", ctx.fontName, "FontWeight", "bold");
title(ax, sprintf("Module Contribution Lollipop @ BER = %.0e", targetBer), "FontName", ctx.fontName, "FontWeight", "bold");
prp_style_axes(ax, ctx);
xlim(ax, [0 max(values) * 1.25]);
prp_export(fig, ctx, "module_lollipop", "stage_evolution");
end

function prp_plot_stage_waterfall_gain(ctx, groupData)
gainTable = groupData.summaryTables.stage_gains;
[targetBer, targetTable] = prp_select_preferred_target(gainTable);
stages = ["Coding", "Soft", "Chain", "Final"];
gains = targetTable.AdjacentGain_dB;
baseVals = [0; cumsum(gains(1:end-1))];
cumVals = cumsum(gains);

fig = prp_figure(ctx);
ax = axes(fig);
hold(ax, "on");
plot(ax, [0.5 numel(gains) + 0.5], [0 0], "--", "Color", ctx.theme.lightGray, "LineWidth", 1.2);

for i = 1:numel(gains)
    xLeft = i - 0.34;
    xRight = i + 0.34;
    yBottom = baseVals(i);
    yTop = cumVals(i);
    patch(ax, [xLeft xRight xRight xLeft], [yBottom yBottom yTop yTop], prp_color(ctx, i), ...
        "FaceAlpha", 0.92, "EdgeColor", "none");
    text(i, (yBottom + yTop) / 2, sprintf("+%.2f", gains(i)), "Parent", ax, ...
        "HorizontalAlignment", "center", "VerticalAlignment", "middle", ...
        "FontName", ctx.fontName, "FontSize", 9, "Color", [1 1 1], "FontWeight", "bold");
end

plot(ax, 1:numel(gains), cumVals, "-o", "Color", [0.15 0.15 0.15], "LineWidth", 1.8, "MarkerSize", 6);
text(numel(gains), cumVals(end), sprintf("  Total %.2f dB", cumVals(end)), "Parent", ax, ...
    "HorizontalAlignment", "left", "VerticalAlignment", "bottom", ...
    "FontName", ctx.fontName, "FontSize", 9, "FontWeight", "bold");

xticks(ax, 1:numel(gains));
xticklabels(ax, cellstr(stages));
xtickangle(ax, 15);
ylabel(ax, "Cumulative SNR saving (dB)", "FontName", ctx.fontName, "FontWeight", "bold");
title(ax, sprintf("Stage Evolution Waterfall @ BER = %.0e", targetBer), "FontName", ctx.fontName, "FontWeight", "bold");
prp_style_axes(ax, ctx);
xlim(ax, [0.5 numel(gains) + 0.65]);
ylim(ax, [0 max(cumVals) * 1.18]);
prp_export(fig, ctx, "stage_waterfall_gain", "stage_evolution");
end

function prp_plot_detector_dumbbell(ctx, groupData)
tbl = groupData.summaryTables.dumbbell;
fig = prp_figure(ctx);
ax = axes(fig);
hold(ax, "on");

rowLabels = strings(height(tbl), 1);
y = 1:height(tbl);
for i = 1:height(tbl)
    rowLabels(i) = sprintf("%s @ %d dB", tbl.Estimator(i), tbl.SNR_dB(i));
    line(ax, [max(tbl.ZF_BER(i), 1e-12) max(tbl.MMSE_BER(i), 1e-12)], [y(i) y(i)], ...
        "Color", ctx.theme.lightGray, "LineWidth", 2.4);
end
scatter(ax, max(tbl.ZF_BER, 1e-12), y, 75, prp_color(ctx, 2), "filled", "DisplayName", "ZF");
scatter(ax, max(tbl.MMSE_BER, 1e-12), y, 75, prp_color(ctx, 1), "filled", "DisplayName", "MMSE");
set(ax, "XScale", "log");
yticks(ax, y);
yticklabels(ax, cellstr(rowLabels));
xlabel(ax, "BER", "FontName", ctx.fontName, "FontWeight", "bold");
title(ax, "Dumbbell Plot: ZF vs MMSE", "FontName", ctx.fontName, "FontWeight", "bold");
legend(ax, "Location", "southoutside", "Orientation", "horizontal", "FontName", ctx.fontName);
prp_style_axes(ax, ctx);
nonzeroVals = [tbl.ZF_BER; tbl.MMSE_BER];
nonzeroVals = nonzeroVals(nonzeroVals > 0);
if ~isempty(nonzeroVals)
    xlim(ax, [max(min(nonzeroVals) / 1.8, 1e-5) max(nonzeroVals) * 1.8]);
end

prp_export(fig, ctx, "detector_dumbbell", "detector_compare");
end

function prp_plot_constellation_panel(ctx, snapshot)
fig = prp_figure(ctx);
tiledlayout(fig, 2, 2, "TileSpacing", "compact", "Padding", "compact");

titles = {"Before Equalization", "LS + ZF", "LS + MMSE", "LMMSE2D + MMSE"};
dataList = {snapshot.preEqSymbols, snapshot.lsZfSymbols, snapshot.lsMmseSymbols, snapshot.lmmseMmseSymbols};

for i = 1:4
    nexttile;
    ax = gca;
    data = dataList{i};
    data = data(1:min(numel(data), 450));
    scatter(ax, real(data), imag(data), 12, prp_color(ctx, i), "filled", "MarkerFaceAlpha", 0.55, "MarkerEdgeAlpha", 0.55);
    hold(ax, "on");
    scatter(ax, [-1 1], [0 0], 65, [0 0 0], "x", "LineWidth", 1.4);
    xlabel(ax, "In-phase", "FontName", ctx.fontName);
    ylabel(ax, "Quadrature", "FontName", ctx.fontName);
    title(ax, titles{i}, "FontName", ctx.fontName, "FontWeight", "bold");
    axis(ax, [-3 3 -3 3]);
    prp_style_axes(ax, ctx);
end

sgtitle(fig, sprintf("Constellation Panel @ %d dB", snapshot.snr_dB), "FontName", ctx.fontName, "FontWeight", "bold");
prp_export(fig, ctx, "detector_constellation_panel", "detector_compare");
end

function prp_plot_channel_heatmap_panel(ctx, snapshot)
fig = prp_figure(ctx);
tiledlayout(fig, 2, 2, "TileSpacing", "compact", "Padding", "compact");

Htrue = squeeze(snapshot.Htrue(1, 1, :, :)).';
Hls = squeeze(snapshot.Hls(1, 1, :, :)).';
Hlmmse = squeeze(snapshot.Hlmmse2d(1, 1, :, :)).';
Herr = abs(Htrue - Hlmmse);

plotData = { ...
    20 * log10(abs(Htrue) + 1e-6), "Ground Truth |H| (dB)"; ...
    20 * log10(abs(Hls) + 1e-6), "LS Estimate |H| (dB)"; ...
    20 * log10(abs(Hlmmse) + 1e-6), "LMMSE2D Estimate |H| (dB)"; ...
    20 * log10(Herr + 1e-6), "Error Map |H-Hhat| (dB)"};

for i = 1:4
    nexttile;
    ax = gca;
    imagesc(ax, plotData{i, 1});
    axis(ax, "xy");
    colorbar(ax);
    xlabel(ax, "OFDM symbol", "FontName", ctx.fontName);
    ylabel(ax, "Subcarrier", "FontName", ctx.fontName);
    title(ax, plotData{i, 2}, "FontName", ctx.fontName, "FontWeight", "bold");
    set(ax, "FontName", ctx.fontName, "FontSize", 10, "LineWidth", 1.0);
end

sgtitle(fig, sprintf("Channel Heatmap Panel @ %d dB", snapshot.snr_dB), "FontName", ctx.fontName, "FontWeight", "bold");
prp_export(fig, ctx, "channel_heatmap_panel", "channel_est_compare");
end

function prp_plot_estimation_nmse_dumbbell(ctx, groupData)
tbl = groupData.summaryTables.nmse_gain;
fig = prp_figure(ctx);
ax = axes(fig);
hold(ax, "on");
y = 1:height(tbl);

for i = 1:height(tbl)
    line(ax, [tbl.LS_NMSE(i) tbl.LMMSE2D_NMSE(i)], [y(i) y(i)], "Color", ctx.theme.lightGray, "LineWidth", 2.5);
end
scatter(ax, tbl.LS_NMSE, y, 80, prp_color(ctx, 2), "filled", "DisplayName", "LS");
scatter(ax, tbl.LMMSE2D_NMSE, y, 80, prp_color(ctx, 1), "filled", "DisplayName", "LMMSE2D");
set(ax, "XScale", "log");
yticks(ax, y);
yticklabels(ax, compose("%d dB", tbl.SNR_dB));
xlabel(ax, "NMSE", "FontName", ctx.fontName, "FontWeight", "bold");
title(ax, "Dumbbell Plot: LS vs LMMSE2D NMSE", "FontName", ctx.fontName, "FontWeight", "bold");
legend(ax, "Location", "southoutside", "Orientation", "horizontal", "FontName", ctx.fontName);
prp_style_axes(ax, ctx);
prp_export(fig, ctx, "estimation_nmse_dumbbell", "channel_est_compare");
end

function prp_plot_complexity_scatter(ctx, groupData)
tbl = groupData.summaryTables.complexity_profile;
perfY = tbl.RequiredSNR_BER1e3_dB;
fallbackMask = ~isfinite(perfY);
perfY(fallbackMask) = tbl.RequiredSNR_BER1e2_dB(fallbackMask);

fig = prp_figure(ctx);
ax = axes(fig);
hold(ax, "on");
sizeData = 70 + 40 * log10(tbl.RuntimeRatio + 1);
scatter(ax, tbl.AvgFrameTime_ms, perfY, sizeData, tbl.RuntimeRatio, "filled");
colormap(ax, turbo(256));
cb = colorbar(ax);
cb.Label.String = "Runtime ratio";
cb.Label.FontName = ctx.fontName;
for i = 1:height(tbl)
    text(tbl.AvgFrameTime_ms(i), perfY(i), "  " + tbl.CaseLabel(i), "Parent", ax, ...
        "FontName", ctx.fontName, "FontSize", 9);
end
xlabel(ax, "Average frame time (ms)", "FontName", ctx.fontName, "FontWeight", "bold");
ylabel(ax, "Required SNR for target BER (dB)", "FontName", ctx.fontName, "FontWeight", "bold");
title(ax, "Complexity-Performance Tradeoff", "FontName", ctx.fontName, "FontWeight", "bold");
set(ax, "YDir", "reverse");
prp_style_axes(ax, ctx);
prp_export(fig, ctx, "complexity_scatter", "complexity_tradeoff");
end

function prp_plot_complexity_runtime_bar(ctx, groupData)
tbl = groupData.summaryTables.complexity_profile;
fig = prp_figure(ctx);
ax = axes(fig);
bar(ax, tbl.AvgFrameTime_ms, "FaceColor", prp_color(ctx, 1), "BarWidth", 0.68);
xticks(ax, 1:height(tbl));
xticklabels(ax, cellstr(tbl.CaseLabel));
xtickangle(ax, 18);
ylabel(ax, "Average frame time (ms)", "FontName", ctx.fontName, "FontWeight", "bold");
title(ax, "Complexity Bar Chart", "FontName", ctx.fontName, "FontWeight", "bold");
prp_style_axes(ax, ctx);
for i = 1:height(tbl)
    text(i, tbl.AvgFrameTime_ms(i), sprintf("%.2f", tbl.AvgFrameTime_ms(i)), "Parent", ax, ...
        "HorizontalAlignment", "center", "VerticalAlignment", "bottom", ...
        "FontName", ctx.fontName, "FontSize", 9);
end
prp_export(fig, ctx, "complexity_runtime_bar", "complexity_tradeoff");
end

function prp_plot_complexity_butterfly(ctx, groupData)
tbl = groupData.summaryTables.complexity_profile;
gain = tbl.GainVsBaseline_BER1e3_dB;
fallbackMask = ~isfinite(gain);
gain(fallbackMask) = tbl.GainVsBaseline_BER1e2_dB(fallbackMask);

fig = prp_figure(ctx);
ax = axes(fig);
hold(ax, "on");
y = 1:height(tbl);
barh(ax, y, -tbl.RuntimeRatio, "FaceColor", prp_color(ctx, 2), "BarWidth", 0.7);
barh(ax, y, gain, "FaceColor", prp_color(ctx, 1), "BarWidth", 0.42);
line(ax, [0 0], [0 height(tbl) + 1], "Color", ctx.theme.gray, "LineWidth", 1.1);
yticks(ax, y);
yticklabels(ax, cellstr(tbl.CaseLabel));
xlabel(ax, "Left: runtime ratio, Right: SNR gain (dB)", "FontName", ctx.fontName, "FontWeight", "bold");
title(ax, "Butterfly Chart: Cost vs Benefit", "FontName", ctx.fontName, "FontWeight", "bold");
legend(ax, {"Runtime ratio", "SNR gain"}, "Location", "southoutside", "Orientation", "horizontal", "FontName", ctx.fontName);
prp_style_axes(ax, ctx);
prp_export(fig, ctx, "complexity_butterfly", "complexity_tradeoff");
end

function prp_plot_complexity_3d_scatter(ctx, groupData)
tbl = groupData.summaryTables.complexity_profile;
fig = prp_figure(ctx);
ax = axes(fig);
scatter3(ax, tbl.AvgFrameTime_ms, max(tbl.NMSE_Ref, 1e-6), max(tbl.BER_Ref, 1e-6), ...
    90, tbl.RuntimeRatio, "filled");
colormap(ax, turbo(256));
cb = colorbar(ax);
cb.Label.String = "Runtime ratio";
cb.Label.FontName = ctx.fontName;
set(ax, "YScale", "log", "ZScale", "log");
xlabel(ax, "Frame time (ms)", "FontName", ctx.fontName, "FontWeight", "bold");
ylabel(ax, "NMSE @ ref SNR", "FontName", ctx.fontName, "FontWeight", "bold");
zlabel(ax, "BER @ ref SNR", "FontName", ctx.fontName, "FontWeight", "bold");
title(ax, "3D Tradeoff: Complexity vs NMSE vs BER", "FontName", ctx.fontName, "FontWeight", "bold");
prp_style_axes(ax, ctx);
view(ax, 36, 24);
for i = 1:height(tbl)
    text(tbl.AvgFrameTime_ms(i), tbl.NMSE_Ref(i), tbl.BER_Ref(i), "  " + tbl.CaseLabel(i), ...
        "Parent", ax, "FontName", ctx.fontName, "FontSize", 9);
end
prp_export(fig, ctx, "complexity_3d_scatter", "complexity_tradeoff");
end

function prp_plot_stage_route_map(ctx, groupData)
tbl = groupData.summaryTables.stage_profile;
fig = prp_figure(ctx);
ax = axes(fig);
axis(ax, [0 10 0 5]);
axis(ax, "off");
title(ax, "System Evolution Route Map", "FontName", ctx.fontName, "FontWeight", "bold");

boxWidth = 1.55;
boxHeight = 1.1;
xPos = linspace(0.5, 8.2, height(tbl));
moduleText = { ...
    "Uncoded + AWGN"; ...
    "Conv + hard"; ...
    "Conv + soft"; ...
    "Pilots + LS + MMSE"; ...
    "LMMSE2D + NR-LDPC"};

for i = 1:height(tbl)
    rectangle(ax, "Position", [xPos(i), 2.0, boxWidth, boxHeight], ...
        "Curvature", 0.08, "FaceColor", prp_color(ctx, i), ...
        "EdgeColor", [0.2 0.2 0.2], "LineWidth", 1.2);
    text(xPos(i) + 0.08, 2.82, char(tbl.CaseLabel(i)), "Parent", ax, ...
        "FontName", ctx.fontName, "FontWeight", "bold", "FontSize", 10);
    text(xPos(i) + 0.08, 2.52, moduleText{i}, "Parent", ax, "FontName", ctx.fontName, "FontSize", 9);
    text(xPos(i) + 0.08, 2.22, sprintf("Complexity %.1f", tbl.ComplexityIndex(i)), ...
        "Parent", ax, "FontName", ctx.fontName, "FontSize", 8);
end

for i = 1:height(tbl) - 1
    line(ax, [xPos(i) + boxWidth, xPos(i + 1)], [2.55 2.55], "Color", ctx.theme.gray, "LineWidth", 1.6);
    plot(ax, xPos(i + 1), 2.55, ">", "Color", ctx.theme.gray, "MarkerFaceColor", ctx.theme.gray, "MarkerSize", 7);
end

text(0.6, 1.2, "Read left to right: each block adds a new capability, while the score line underneath highlights the engineering cost that comes with the gain.", ...
    "Parent", ax, "FontName", ctx.fontName, "FontSize", 9);
prp_export(fig, ctx, "stage_route_map", "stage_evolution");
end

function prp_plot_stage_sankey(ctx)
fig = prp_figure(ctx);
ax = axes(fig);
axis(ax, [0 10 0 6]);
axis(ax, "off");
title(ax, "System Information Flow Sankey", "FontName", ctx.fontName, "FontWeight", "bold");

nodes = { ...
    [0.4 4.3 1.2 0.6], "Input bits"; ...
    [1.9 4.3 1.2 0.6], "Coding"; ...
    [3.4 4.3 1.2 0.6], "Interleaving"; ...
    [4.9 4.3 1.4 0.6], "BPSK + STBC + OFDM"; ...
    [6.8 4.3 1.2 0.6], "Detector"; ...
    [8.3 4.3 1.2 0.6], "Decoder"; ...
    [9.4 4.3 0.4 0.6], "Out"; ...
    [4.9 1.7 1.4 0.6], "Pilot branch"; ...
    [6.8 1.7 1.2 0.6], "CSI estimation"};

for i = 1:size(nodes, 1)
    rect = nodes{i, 1};
    rectangle(ax, "Position", rect, "Curvature", 0.08, ...
        "FaceColor", prp_color(ctx, i), "EdgeColor", [0.2 0.2 0.2], "LineWidth", 1.0);
    text(rect(1) + rect(3) / 2, rect(2) + rect(4) / 2, nodes{i, 2}, "Parent", ax, ...
        "HorizontalAlignment", "center", "VerticalAlignment", "middle", ...
        "FontName", ctx.fontName, "FontSize", 9, "FontWeight", "bold");
end

prp_flow_patch(ax, [1.6 4.6], [1.9 4.6], 0.28, prp_color(ctx, 1));
prp_flow_patch(ax, [3.1 4.6], [3.4 4.6], 0.28, prp_color(ctx, 2));
prp_flow_patch(ax, [4.6 4.6], [4.9 4.6], 0.28, prp_color(ctx, 3));
prp_flow_patch(ax, [6.3 4.6], [6.8 4.6], 0.34, prp_color(ctx, 4));
prp_flow_patch(ax, [8.0 4.6], [8.3 4.6], 0.28, prp_color(ctx, 5));
prp_flow_patch(ax, [9.5 4.6], [9.4 4.6], 0.24, prp_color(ctx, 6));
prp_flow_patch(ax, [6.3 2.0], [6.8 2.0], 0.22, prp_color(ctx, 8));
prp_flow_patch(ax, [5.6 4.3], [5.6 2.3], 0.16, prp_color(ctx, 7));
prp_flow_patch(ax, [7.4 2.3], [7.4 4.3], 0.18, prp_color(ctx, 8));

text(0.6, 0.8, "The lower pilot-estimation branch feeds CSI into the detector, making the estimator contribution visually explicit for presentation.", ...
    "Parent", ax, "FontName", ctx.fontName, "FontSize", 9);
prp_export(fig, ctx, "stage_sankey", "stage_evolution");
end

function prp_plot_stage_radar(ctx, groupData)
tbl = groupData.summaryTables.stage_profile;
labels = {"BER", "BLER", "CSI quality", "Robustness", "Efficiency", "Completeness"};
selected = [1, 4, height(tbl)];
theta = linspace(0, 2 * pi, numel(labels) + 1);

berScore = prp_normalize_low(tbl.BER_Ref(selected));
blerScore = prp_normalize_low(tbl.BLER_Ref(selected));
csiScore = prp_normalize_low(tbl.NMSE_Ref(selected));
robustScore = [0.25; 0.7; 1.0];
efficiencyScore = prp_normalize_low(tbl.AvgRuntime_s(selected));
completeScore = prp_normalize_high(tbl.CapabilityIndex(selected));

scoreMatrix = [berScore(:), blerScore(:), csiScore(:), robustScore(:), efficiencyScore(:), completeScore(:)];

fig = prp_figure(ctx);
ax = axes(fig);
hold(ax, "on");
axis(ax, "equal");
axis(ax, [-1.25 1.25 -1.25 1.25]);
axis(ax, "off");
title(ax, "Radar Comparison: Basic vs Mid vs Final", "FontName", ctx.fontName, "FontWeight", "bold");

for r = 0.2:0.2:1.0
    plot(ax, r * cos(theta), r * sin(theta), ":", "Color", ctx.theme.lightGray);
end
for i = 1:numel(labels)
    plot(ax, [0 cos(theta(i))], [0 sin(theta(i))], "-", "Color", ctx.theme.lightGray);
    text(1.12 * cos(theta(i)), 1.12 * sin(theta(i)), labels{i}, "Parent", ax, ...
        "FontName", ctx.fontName, "HorizontalAlignment", "center");
end

for i = 1:size(scoreMatrix, 1)
    values = [scoreMatrix(i, :) scoreMatrix(i, 1)];
    plot(ax, values .* cos(theta), values .* sin(theta), "-", "Color", prp_color(ctx, i), "LineWidth", 2.0, ...
        "DisplayName", char(tbl.CaseLabel(selected(i))));
    scatter(ax, values(1:end-1) .* cos(theta(1:end-1)), values(1:end-1) .* sin(theta(1:end-1)), ...
        35, prp_color(ctx, i), "filled");
end

legend(ax, "Location", "southoutside", "Orientation", "horizontal", "FontName", ctx.fontName);
prp_export(fig, ctx, "stage_radar", "stage_evolution");
end

function prp_plot_robustness_surface(ctx, tableData, yField, zMetric, titleText, plotName)
[xGrid, yGrid, zGrid] = prp_surface_grid(tableData, "SNR_dB", yField, zMetric);
fig = prp_figure(ctx);
ax = axes(fig);
if strcmpi(zMetric, "BER") || strcmpi(zMetric, "NMSE")
    zPlot = log10(max(zGrid, 1e-6));
    zLabel = "log10(metric)";
else
    zPlot = zGrid;
    zLabel = zMetric;
end
surf(ax, xGrid, yGrid, zPlot, "EdgeColor", "none", "FaceAlpha", 0.95);
colormap(ax, turbo(256));
colorbar(ax);
view(ax, 42, 28);
xlabel(ax, "SNR (dB)", "FontName", ctx.fontName, "FontWeight", "bold");
ylabel(ax, strrep(yField, "_", " "), "FontName", ctx.fontName, "FontWeight", "bold");
zlabel(ax, zLabel, "FontName", ctx.fontName, "FontWeight", "bold");
title(ax, titleText, "FontName", ctx.fontName, "FontWeight", "bold");
prp_style_axes(ax, ctx);
prp_export(fig, ctx, plotName, "robustness_3d");
end

function prp_plot_robustness_heatmap(ctx, tableData, yField, zMetric, titleText, plotName, logMetric)
[xGrid, yGrid, zGrid] = prp_surface_grid(tableData, "SNR_dB", yField, zMetric);
fig = prp_figure(ctx);
ax = axes(fig);
if logMetric
    imagesc(ax, unique(xGrid(:)), unique(yGrid(:)), log10(max(zGrid, 1e-6)));
    c = colorbar(ax);
    c.Label.String = "log10(metric)";
else
    imagesc(ax, unique(xGrid(:)), unique(yGrid(:)), zGrid);
    colorbar(ax);
end
axis(ax, "xy");
xlabel(ax, "SNR (dB)", "FontName", ctx.fontName, "FontWeight", "bold");
ylabel(ax, strrep(yField, "_", " "), "FontName", ctx.fontName, "FontWeight", "bold");
title(ax, titleText, "FontName", ctx.fontName, "FontWeight", "bold");
prp_style_axes(ax, ctx);
prp_export(fig, ctx, plotName, "robustness_3d");
end

function [xGrid, yGrid, zGrid] = prp_surface_grid(tableData, xField, yField, zField)
xVals = unique(tableData.(xField));
yVals = unique(tableData.(yField));
[xGrid, yGrid] = meshgrid(xVals, yVals);
zGrid = NaN(numel(yVals), numel(xVals));
for ix = 1:numel(xVals)
    for iy = 1:numel(yVals)
        mask = tableData.(xField) == xVals(ix) & tableData.(yField) == yVals(iy);
        if any(mask)
            zGrid(iy, ix) = tableData.(zField)(find(mask, 1, "first"));
        end
    end
end
end

function [targetBer, subset] = prp_select_preferred_target(gainTable)
targets = unique(gainTable.TargetBER, "stable");
subset = table();
targetBer = targets(1);
bestCount = -1;
for i = 1:numel(targets)
    current = gainTable(gainTable.TargetBER == targets(i), :);
    currentCount = sum(isfinite(current.AdjacentGain_dB));
    if currentCount > bestCount || (currentCount == bestCount && targets(i) > targetBer)
        targetBer = targets(i);
        subset = current;
        bestCount = currentCount;
    end
end
end

function scores = prp_normalize_low(values)
values = values(:);
values(~isfinite(values) | values <= 0) = max(min(values(isfinite(values))), 1e-6);
scores = prp_normalize_high(-log10(max(values, 1e-6)));
end

function scores = prp_normalize_high(values)
values = values(:);
finiteMask = isfinite(values);
if ~any(finiteMask)
    scores = 0.5 * ones(size(values));
    return;
end
values(~finiteMask) = min(values(finiteMask));
vmin = min(values);
vmax = max(values);
if abs(vmax - vmin) < 1e-12
    scores = 0.5 * ones(size(values));
else
    scores = (values - vmin) / (vmax - vmin);
end
end

function prp_flow_patch(ax, startPt, endPt, width, colorVal)
x = linspace(startPt(1), endPt(1), 80);
y = linspace(startPt(2), endPt(2), 80);
curve = sin(linspace(0, pi, 80)) * 0.08;
if abs(startPt(2) - endPt(2)) > 0.2
    y = y + curve .* sign(endPt(2) - startPt(2));
end
upperX = x;
upperY = y + width / 2;
lowerX = fliplr(x);
lowerY = fliplr(y - width / 2);
patch(ax, [upperX lowerX], [upperY lowerY], colorVal, "FaceAlpha", 0.35, "EdgeColor", "none");
end

function prp_write_summary(ctx, outputs)
fid = fopen(ctx.summaryPath, "w");
if fid < 0
    return;
end
cleaner = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, "# Presentation Experiment Suite Summary\n\n");
fprintf(fid, "- Mode: `%s`\n", ctx.mode);
fprintf(fid, "- Result root: `%s`\n", ctx.resultRoot);
fprintf(fid, "- Generated at: `%s`\n\n", datestr(now, 31));

rows = repmat(struct("Category", "", "Item", "", "Value", NaN, "Note", ""), 0, 1);

if isfield(outputs, "stage_evolution")
    gains = outputs.stage_evolution.summaryTables.stage_gains;
    [targetBer, targetGain] = prp_select_preferred_target(gains);
    finalGain = targetGain.BaselineGain_dB(end);
    fprintf(fid, "## Stage Evolution\n\n");
    fprintf(fid, "- Preferred reporting target BER: `%.0e`\n", targetBer);
    fprintf(fid, "- Final stage gain over Stage 1: `%.2f dB`\n\n", finalGain);

    rows(end + 1, 1) = struct("Category", "Stage evolution", "Item", "Final gain vs Stage 1 (dB)", ...
        "Value", finalGain, "Note", sprintf("Target BER %.0e", targetBer)); %#ok<AGROW>
end

if isfield(outputs, "coding_compare")
    gainTbl = outputs.coding_compare.summaryTables.gain_vs_uncoded;
    mask = gainTbl.TargetBER == 1e-3 & gainTbl.CaseLabel == "NR-LDPC";
    if ~any(mask)
        mask = gainTbl.TargetBER == 1e-2 & gainTbl.CaseLabel == "NR-LDPC";
    end
    if any(mask)
        gainVal = gainTbl.SNRGain_dB(mask);
        fprintf(fid, "## Coding Compare\n\n");
        fprintf(fid, "- NR-LDPC gain over Uncoded: `%.2f dB`\n\n", gainVal);
        rows(end + 1, 1) = struct("Category", "Coding", "Item", "NR-LDPC gain vs Uncoded (dB)", ...
            "Value", gainVal, "Note", "Preferred BER target"); %#ok<AGROW>
    end
end

if isfield(outputs, "detector_compare")
    detTbl = outputs.detector_compare.summaryTables.dumbbell;
    mask = detTbl.Estimator == "LMMSE2D" & detTbl.SNR_dB == ctx.referenceSnr;
    if any(mask)
        pct = detTbl.ReductionPct(mask);
        fprintf(fid, "## Detector Compare\n\n");
        fprintf(fid, "- MMSE BER reduction over ZF at `%d dB` with LMMSE2D: `%.1f%%`\n\n", ctx.referenceSnr, pct);
        rows(end + 1, 1) = struct("Category", "Detector", "Item", "MMSE BER reduction (%)", ...
            "Value", pct, "Note", sprintf("LMMSE2D @ %d dB", ctx.referenceSnr)); %#ok<AGROW>
    end
end

if isfield(outputs, "channel_est_compare")
    nmseTbl = outputs.channel_est_compare.summaryTables.nmse_gain;
    mask = nmseTbl.SNR_dB == 5;
    if any(mask)
        pct = nmseTbl.NMSE_DropPct(mask);
        fprintf(fid, "## Channel Estimation\n\n");
        fprintf(fid, "- LMMSE2D NMSE reduction over LS at `5 dB`: `%.1f%%`\n\n", pct);
        rows(end + 1, 1) = struct("Category", "Channel estimation", "Item", "LMMSE2D NMSE drop (%)", ...
            "Value", pct, "Note", "Compared with LS at 5 dB"); %#ok<AGROW>
    end
end

if isfield(outputs, "complexity_tradeoff")
    compTbl = outputs.complexity_tradeoff.summaryTables.complexity_profile;
    mask = compTbl.CaseLabel == "Final NR-LDPC";
    if any(mask)
        ratio = compTbl.RuntimeRatio(mask);
        gainVal = compTbl.GainVsBaseline_BER1e3_dB(mask);
        if ~isfinite(gainVal)
            gainVal = compTbl.GainVsBaseline_BER1e2_dB(mask);
        end
        fprintf(fid, "## Complexity Tradeoff\n\n");
        fprintf(fid, "- Final NR-LDPC runtime ratio vs baseline: `%.2fx`\n", ratio);
        fprintf(fid, "- Final NR-LDPC performance gain vs baseline: `%.2f dB`\n\n", gainVal);
        rows(end + 1, 1) = struct("Category", "Complexity", "Item", "Final runtime ratio", ...
            "Value", ratio, "Note", "Compared with Baseline Uncoded"); %#ok<AGROW>
        rows(end + 1, 1) = struct("Category", "Complexity", "Item", "Final performance gain (dB)", ...
            "Value", gainVal, "Note", "Compared with Baseline Uncoded"); %#ok<AGROW>
    end
end

if isfield(outputs, "robustness_3d")
    pilotTbl = outputs.robustness_3d.pilotSurfaceTable;
    lowMask = pilotTbl.SNR_dB == min(pilotTbl.SNR_dB);
    [~, bestIdx] = min(pilotTbl.NMSE(lowMask));
    lowRows = pilotTbl(lowMask, :);
    bestDensity = lowRows.PilotDensity(bestIdx);
    fprintf(fid, "## Robustness 3D\n\n");
    fprintf(fid, "- Best pilot density at lowest tested SNR: `%.3f`\n\n", bestDensity);
    rows(end + 1, 1) = struct("Category", "Robustness", "Item", "Best pilot density at lowest SNR", ...
        "Value", bestDensity, "Note", "Based on minimum NMSE"); %#ok<AGROW>
end

if ~isempty(rows)
    writetable(struct2table(rows), fullfile(ctx.summaryDir, "master_key_metrics.csv"));
end
end

function prp_write_guide(ctx, outputs)
fid = fopen(ctx.guidePath, "w");
if fid < 0
    return;
end
cleaner = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, "# Presentation Figure Guide\n\n");
fprintf(fid, "This file explains how to present each key figure in the PPT.\n");
fprintf(fid, "Use the number first, then the trend, then the conclusion.\n\n");

if isfield(outputs, "stage_evolution")
    gains = outputs.stage_evolution.summaryTables.stage_gains;
    [targetBer, targetGain] = prp_select_preferred_target(gains);
    fprintf(fid, "## stage_ber_waterfall\n\n");
    fprintf(fid, "- Read left to right: a curve further left is better because it reaches the same BER with lower SNR.\n");
    fprintf(fid, "- The dashed line marks the preferred reporting target BER %.0e.\n", targetBer);
    fprintf(fid, "- The stage markers show where each stage reaches that target, so the evolution path is visible directly.\n");
    fprintf(fid, "- Main message: the final stage saves %.2f dB over Stage 1 at this BER target.\n\n", targetGain.BaselineGain_dB(end));

    fprintf(fid, "## stage_gain_bar\n\n");
    fprintf(fid, "- This chart shows total gain of each stage relative to Stage 1 only.\n");
    fprintf(fid, "- Longer bar means larger total improvement over the baseline.\n");
    fprintf(fid, "- Use it to answer: after all previous upgrades are counted, how far has each stage moved the system?\n\n");

    fprintf(fid, "## module_lollipop\n\n");
    fprintf(fid, "- This chart shows adjacent gain only, not cumulative gain.\n");
    fprintf(fid, "- Each point answers one question: how many dB did this module save compared with the immediately previous stage?\n");
    fprintf(fid, "- Use it to compare Coding, Soft decoding, Receiver-chain upgrade, and Final enhancement.\n\n");

    fprintf(fid, "## stage_waterfall_gain\n\n");
    fprintf(fid, "- This is the cumulative gain chart.\n");
    fprintf(fid, "- Each colored block adds the next module gain on top of the previous total, so the step-by-step build-up is explicit.\n");
    fprintf(fid, "- Use it to tell the story: coding first, then soft decoding, then receiver-chain refinement, then final LMMSE2D plus NR-LDPC enhancement.\n\n");
end

if isfield(outputs, "coding_compare")
    gainTbl = outputs.coding_compare.summaryTables.gain_vs_uncoded;
    mask = gainTbl.CaseLabel == "NR-LDPC" & gainTbl.TargetBER == 1e-3;
    if ~any(mask)
        mask = gainTbl.CaseLabel == "NR-LDPC" & gainTbl.TargetBER == 1e-2;
    end
    gainVal = gainTbl.SNRGain_dB(mask);
    fprintf(fid, "## coding_ber_curve / coding_bler_curve\n\n");
    fprintf(fid, "- Compare the coding schemes at the same detector and channel estimator so the coding contribution is isolated.\n");
    fprintf(fid, "- BER shows bit-level improvement and BLER shows packet-level reliability.\n");
    fprintf(fid, "- Focus on the right side of the curve where Conv + Soft and NR-LDPC separate; NR-LDPC provides about %.2f dB gain over Uncoded at the target region.\n\n", gainVal);
end

if isfield(outputs, "detector_compare")
    detTbl = outputs.detector_compare.summaryTables.dumbbell;
    maskLs = detTbl.Estimator == "LS" & detTbl.SNR_dB == ctx.referenceSnr;
    maskLm = detTbl.Estimator == "LMMSE2D" & detTbl.SNR_dB == ctx.referenceSnr;
    fprintf(fid, "## detector_dumbbell\n\n");
    fprintf(fid, "- Each row compares ZF and MMSE at the same SNR and same estimator.\n");
    fprintf(fid, "- The wider the horizontal gap, the larger the BER difference between the two detectors.\n");
    if any(maskLs)
        fprintf(fid, "- At %d dB with LS, MMSE reduces BER by %.1f%%.\n", ctx.referenceSnr, detTbl.ReductionPct(maskLs));
    end
    if any(maskLm)
        fprintf(fid, "- At %d dB with LMMSE2D, MMSE reduces BER by %.1f%%.\n\n", ctx.referenceSnr, detTbl.ReductionPct(maskLm));
    else
        fprintf(fid, "\n");
    end

    fprintf(fid, "## detector_constellation_panel\n\n");
    fprintf(fid, "- Read this panel as progressive clustering around the ideal BPSK points at -1 and +1.\n");
    fprintf(fid, "- The four panels should move from diffuse cloud to tighter clusters, which visually matches the detector improvement story.\n");
    fprintf(fid, "- Use it as the visual proof behind the BER differences in the detector plots.\n\n");
end

if isfield(outputs, "channel_est_compare")
    nmseTbl = outputs.channel_est_compare.summaryTables.nmse_gain;
    mask = nmseTbl.SNR_dB == 5;
    fprintf(fid, "## estimation_nmse_curve / estimation_nmse_dumbbell\n\n");
    fprintf(fid, "- NMSE measures channel-estimation accuracy, so lower is better.\n");
    fprintf(fid, "- The curve shows the global trend, while the dumbbell highlights the LS vs LMMSE2D gap at selected SNR points.\n");
    if any(mask)
        fprintf(fid, "- At 5 dB, LMMSE2D reduces NMSE by %.1f%% relative to LS.\n\n", nmseTbl.NMSE_DropPct(mask));
    else
        fprintf(fid, "\n");
    end

    fprintf(fid, "## channel_heatmap_panel\n\n");
    fprintf(fid, "- Compare the Ground Truth, LS, and LMMSE2D heatmaps visually.\n");
    fprintf(fid, "- The final error map should look weaker and smoother than the LS mismatch, supporting the NMSE and BER results.\n\n");
end

if isfield(outputs, "complexity_tradeoff")
    compTbl = outputs.complexity_tradeoff.summaryTables.complexity_profile;
    mask = compTbl.CaseLabel == "Final NR-LDPC";
    gainVal = compTbl.GainVsBaseline_BER1e3_dB(mask);
    if ~isfinite(gainVal)
        gainVal = compTbl.GainVsBaseline_BER1e2_dB(mask);
    end
    fprintf(fid, "## complexity_scatter / complexity_runtime_bar / complexity_butterfly / complexity_3d_scatter\n\n");
    fprintf(fid, "- These figures answer the engineering question: how much performance improvement is worth how much runtime cost?\n");
    fprintf(fid, "- Use the scatter for overall tradeoff, the runtime bar for absolute cost, and the butterfly chart for side-by-side cost vs gain storytelling.\n");
    fprintf(fid, "- The final scheme delivers about %.2f dB gain, but with a higher runtime ratio, so this is the performance-cost tradeoff point.\n\n", gainVal);
end

if isfield(outputs, "robustness_3d")
    fprintf(fid, "## robustness_nmse_surface / robustness_ber_surface\n\n");
    fprintf(fid, "- Use the 3D surfaces to show how two variables jointly affect performance, not just one-dimensional trends.\n");
    fprintf(fid, "- The NMSE surface links pilot density and SNR, and the BER surface links Doppler and SNR.\n");
    fprintf(fid, "- These plots support the claim that the final design is not only strong in static BER, but also robust under more realistic channel changes.\n\n");

    fprintf(fid, "## robustness_nmse_heatmap / robustness_ber_heatmap\n\n");
    fprintf(fid, "- Use the heatmaps as the PPT-friendly 2D companion to the 3D surfaces.\n");
    fprintf(fid, "- They make the best operating region easier to point out during the oral presentation.\n\n");
end

return;

fprintf(fid, "# 汇报图说明\n\n");
fprintf(fid, "下面按图说明每张关键图适合讲什么、怎么看、该强调哪组数据。\n\n");

if isfield(outputs, "stage_evolution")
    gains = outputs.stage_evolution.summaryTables.stage_gains;
    [targetBer, targetGain] = prp_select_preferred_target(gains);
    fprintf(fid, "## stage_ber_waterfall\n\n");
    fprintf(fid, "- 看法：从 Stage 1 到 Stage 5，曲线应整体向左下移动，说明系统是逐步增强而不是一次性跳到最终版。\n");
    fprintf(fid, "- 讲解重点：优先指向 `%s` 对应的目标 BER `%.0e`，最终阶段相对基线累计节省约 `%.2f dB`。\n\n", ...
        targetGain.ToStage(end), targetBer, targetGain.BaselineGain_dB(end));

    fprintf(fid, "## stage_gain_bar\n\n");
    fprintf(fid, "- 看法：分组柱状图把每一步模块增益拆开，适合回答“哪一步最值钱”。\n");
    fprintf(fid, "- 讲解重点：比较两种目标 BER 下的柱高，说明模块收益是否稳定。\n\n");

    fprintf(fid, "## module_lollipop\n\n");
    fprintf(fid, "- 看法：棒棒糖图突出单模块贡献，视觉上比普通柱图更适合答辩时快速点名。\n");
    fprintf(fid, "- 讲解重点：先讲软判决带来的增益，再讲完整接收链与最终增强版的叠加收益。\n\n");

    fprintf(fid, "## stage_waterfall_gain\n\n");
    fprintf(fid, "- 看法：级联柱图展示累计 SNR 节省是如何一段段叠出来的。\n");
    fprintf(fid, "- 讲解重点：用“从基线走到最终版，总共省了多少 dB”来收束演进故事。\n\n");

    fprintf(fid, "## stage_route_map / stage_sankey / stage_radar\n\n");
    fprintf(fid, "- 看法：路线图适合讲项目版本演进，桑基图适合讲接收机信息流，雷达图适合一页总结基础版、中间版、最终版的综合能力。\n");
    fprintf(fid, "- 讲解重点：路线图讲“加了什么”，桑基图讲“模块如何协同”，雷达图讲“综合指标如何平衡”。\n\n");
end

if isfield(outputs, "coding_compare")
    gainTbl = outputs.coding_compare.summaryTables.gain_vs_uncoded;
    mask = gainTbl.CaseLabel == "NR-LDPC" & gainTbl.TargetBER == 1e-3;
    if ~any(mask)
        mask = gainTbl.CaseLabel == "NR-LDPC" & gainTbl.TargetBER == 1e-2;
    end
    gainVal = gainTbl.SNRGain_dB(mask);
    fprintf(fid, "## coding_ber_curve / coding_bler_curve\n\n");
    fprintf(fid, "- 看法：BER 图讲逐比特可靠性，BLER 图讲整帧可用性，两张图结合更适合答辩。\n");
    fprintf(fid, "- 讲解重点：NR-LDPC 相对 Uncoded 的增益大约为 `%.2f dB`，卷积码软判决明显优于硬判决。\n\n", gainVal);
end

if isfield(outputs, "detector_compare")
    detTbl = outputs.detector_compare.summaryTables.dumbbell;
    maskLs = detTbl.Estimator == "LS" & detTbl.SNR_dB == ctx.referenceSnr;
    maskLm = detTbl.Estimator == "LMMSE2D" & detTbl.SNR_dB == ctx.referenceSnr;
    fprintf(fid, "## detector_dumbbell\n\n");
    fprintf(fid, "- 看法：哑铃图横向看同一 SNR 点下 ZF 与 MMSE 的距离，距离越大说明 MMSE 优势越明显。\n");
    fprintf(fid, "- 讲解重点：在 `%d dB` 时，LS 条件下 MMSE 大约降低 `%.1f%%` BER，LMMSE2D 条件下大约降低 `%.1f%%` BER。\n\n", ...
        ctx.referenceSnr, detTbl.ReductionPct(maskLs), detTbl.ReductionPct(maskLm));

    fprintf(fid, "## detector_constellation_panel\n\n");
    fprintf(fid, "- 看法：四联星座图最适合直观说明“估计器 + 检测器”联合作用，散点越集中说明接收端恢复越稳定。\n");
    fprintf(fid, "- 讲解重点：从均衡前到 LMMSE2D + MMSE，点云逐步收敛，这是曲线收益的视觉证据。\n\n");
end

if isfield(outputs, "channel_est_compare")
    nmseTbl = outputs.channel_est_compare.summaryTables.nmse_gain;
    mask = nmseTbl.SNR_dB == 5;
    fprintf(fid, "## estimation_nmse_curve / estimation_nmse_dumbbell\n\n");
    fprintf(fid, "- 看法：NMSE 曲线说明估计误差随 SNR 下降，哑铃图则把 LS 与 LMMSE2D 的差值钉在关键 SNR 点上。\n");
    fprintf(fid, "- 讲解重点：在 `5 dB` 时，LMMSE2D 相对 LS 的 NMSE 下降约 `%.1f%%`。\n\n", nmseTbl.NMSE_DropPct(mask));

    fprintf(fid, "## channel_heatmap_panel\n\n");
    fprintf(fid, "- 看法：热力图四联图把真值、LS、LMMSE2D 和误差图放在一起，是解释“为什么 BER 变好”的最好证据。\n");
    fprintf(fid, "- 讲解重点：强调 LMMSE2D 不只是数值变小，而是二维结构恢复更平滑、误差块更少。\n\n");
end

if isfield(outputs, "complexity_tradeoff")
    compTbl = outputs.complexity_tradeoff.summaryTables.complexity_profile;
    mask = compTbl.CaseLabel == "Final NR-LDPC";
    gainVal = compTbl.GainVsBaseline_BER1e3_dB(mask);
    if ~isfinite(gainVal)
        gainVal = compTbl.GainVsBaseline_BER1e2_dB(mask);
    end
    fprintf(fid, "## complexity_scatter / complexity_runtime_bar / complexity_butterfly / complexity_3d_scatter\n\n");
    fprintf(fid, "- 看法：这一组图用来回答“性能是不是靠更高复杂度换来的，以及值不值”。\n");
    fprintf(fid, "- 讲解重点：最终方案大约 `%.2fx` 的运行代价换来 `%.2f dB` 的性能收益；蝴蝶图最适合一句话总结“左边是成本，右边是收益”。\n\n", ...
        compTbl.RuntimeRatio(mask), gainVal);
end

if isfield(outputs, "robustness_3d")
    fprintf(fid, "## robustness_nmse_surface / robustness_ber_surface\n\n");
    fprintf(fid, "- 看法：3D 曲面图体现“两个因素同时变化”时系统表现如何，比单条曲线更适合答辩展示鲁棒性结论。\n");
    fprintf(fid, "- 讲解重点：NMSE 曲面用来讲导频密度与 SNR 的联合影响，BER 曲面用来讲动态信道下多普勒升高会把性能面整体抬高。\n\n");

    fprintf(fid, "## robustness_nmse_heatmap / robustness_ber_heatmap\n\n");
    fprintf(fid, "- 看法：热力图是 3D 图的 PPT 友好补充版，适合在答辩时快速指着颜色变化讲趋势。\n");
    fprintf(fid, "- 讲解重点：先看低 SNR 区域颜色最敏感，再说明高 SNR 时系统对参数变化更稳健。\n\n");
end
end
