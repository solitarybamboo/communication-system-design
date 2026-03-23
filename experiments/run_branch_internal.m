function branchInternal = run_branch_internal(frameworkCfg, routeCompare)
if nargin < 1 || isempty(frameworkCfg)
    frameworkCfg = default_experiment_framework_config();
end
if nargin < 2 || isempty(routeCompare)
    routeCompare = run_route_compare(frameworkCfg);
end

branchInternal = struct();
focusSnrDb = choose_focus_snr(routeCompare, frameworkCfg, "E");
cleanConstellationSnrDb = choose_clean_constellation_snr(routeCompare, frameworkCfg, "E", focusSnrDb);

detectorRoutes = get_route_catalog(frameworkCfg, "branch_detector");
estimatorRoutes = get_route_catalog(frameworkCfg, "branch_estimator");
codingRoutes = get_route_catalog(frameworkCfg, "branch_coding");
comboRoutes = get_route_catalog(frameworkCfg, "branch_combo");

for i = 1:numel(detectorRoutes)
    if i == 1
        branchInternal.detector = run_route_case(detectorRoutes(i), routeCompare.mainSnrDb, frameworkCfg, "branch");
        if numel(detectorRoutes) > 1
            branchInternal.detector(numel(detectorRoutes), 1) = branchInternal.detector;
        end
    else
        branchInternal.detector(i) = run_route_case(detectorRoutes(i), routeCompare.mainSnrDb, frameworkCfg, "branch"); %#ok<AGROW>
    end
end
for i = 1:numel(estimatorRoutes)
    if i == 1
        branchInternal.estimator = run_route_case(estimatorRoutes(i), routeCompare.mainSnrDb, frameworkCfg, "branch");
        if numel(estimatorRoutes) > 1
            branchInternal.estimator(numel(estimatorRoutes), 1) = branchInternal.estimator;
        end
    else
        branchInternal.estimator(i) = run_route_case(estimatorRoutes(i), routeCompare.mainSnrDb, frameworkCfg, "branch"); %#ok<AGROW>
    end
end
for i = 1:numel(codingRoutes)
    if i == 1
        branchInternal.coding = run_route_case(codingRoutes(i), routeCompare.mainSnrDb, frameworkCfg, "branch");
        if numel(codingRoutes) > 1
            branchInternal.coding(numel(codingRoutes), 1) = branchInternal.coding;
        end
    else
        branchInternal.coding(i) = run_route_case(codingRoutes(i), routeCompare.mainSnrDb, frameworkCfg, "branch"); %#ok<AGROW>
    end
end
for i = 1:numel(comboRoutes)
    if i == 1
        branchInternal.combo = run_route_case(comboRoutes(i), focusSnrDb, frameworkCfg, "branch");
        if numel(comboRoutes) > 1
            branchInternal.combo(numel(comboRoutes), 1) = branchInternal.combo;
        end
    else
        branchInternal.combo(i) = run_route_case(comboRoutes(i), focusSnrDb, frameworkCfg, "branch"); %#ok<AGROW>
    end
end

lsDebugRoute = estimatorRoutes(2);
lsDebugRoute.captureDebug = true;
lmmseDebugRoute = estimatorRoutes(3);
lmmseDebugRoute.captureDebug = true;
branchInternal.csiLs = run_route_case(lsDebugRoute, focusSnrDb, frameworkCfg, "branch");
branchInternal.csiLmmse = run_route_case(lmmseDebugRoute, focusSnrDb, frameworkCfg, "branch");
branchInternal.constellationSnrThreshold = focusSnrDb;
branchInternal.constellationSnrClean = cleanConstellationSnrDb;
branchInternal.constellationLsThreshold = branchInternal.csiLs;
branchInternal.constellationLmmseThreshold = branchInternal.csiLmmse;
branchInternal.constellationLsClean = run_route_case(lsDebugRoute, cleanConstellationSnrDb, frameworkCfg, "branch");
branchInternal.constellationLmmseClean = run_route_case(lmmseDebugRoute, cleanConstellationSnrDb, frameworkCfg, "branch");

branchInternal.detectorMetricTable = build_route_metric_table(branchInternal.detector);
branchInternal.estimatorMetricTable = build_route_metric_table(branchInternal.estimator);
branchInternal.codingMetricTable = build_route_metric_table(branchInternal.coding);
branchInternal.comboTable = build_combo_table(branchInternal.combo, focusSnrDb);

save(fullfile(frameworkCfg.paths.rawDir, "branch_internal_results.mat"), "branchInternal");
writetable(branchInternal.detectorMetricTable, fullfile(frameworkCfg.paths.tableDir, "branch_detector_metrics.csv"));
writetable(branchInternal.estimatorMetricTable, fullfile(frameworkCfg.paths.tableDir, "branch_estimator_metrics.csv"));
writetable(branchInternal.codingMetricTable, fullfile(frameworkCfg.paths.tableDir, "branch_coding_metrics.csv"));
writetable(branchInternal.comboTable, fullfile(frameworkCfg.paths.tableDir, "branch_combo_heatmap.csv"));

plot_ber_curves(branchInternal.detector, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "branch_detector_ber.png"), ...
    "E Detector BER");
plot_bler_curves(branchInternal.detector, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "branch_detector_bler.png"), ...
    "E Detector BLER");
plot_ber_curves(branchInternal.estimator, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "branch_estimator_ber.png"), ...
    "E Estimator BER");
plot_bler_curves(branchInternal.estimator, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "branch_estimator_bler.png"), ...
    "E Estimator BLER");
plot_nmse_curves(branchInternal.estimator, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "branch_estimator_nmse.png"), ...
    "E Estimator NMSE");
plot_nmse_ber_link(branchInternal.estimator, frameworkCfg, ...
    fullfile(frameworkCfg.paths.figureDir, "branch_nmse_ber_link.png"), ...
    "Estimator NMSE-BER Link");
plot_ber_curves(branchInternal.coding, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "branch_coding_ber.png"), ...
    "E Coding BER");
plot_bler_curves(branchInternal.coding, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "branch_coding_bler.png"), ...
    "E Coding BLER");
plot_combo_heatmap(branchInternal.comboTable, frameworkCfg, ...
    fullfile(frameworkCfg.paths.figureDir, "branch_combo_heatmap.png"), "BER", "Estimator x Detector BER");
plot_combo_heatmap(branchInternal.comboTable, frameworkCfg, ...
    fullfile(frameworkCfg.paths.figureDir, "branch_combo_nmse_heatmap.png"), "NMSE", "Estimator x Detector NMSE");

if isfield(branchInternal.csiLs, "debug") && isfield(branchInternal.csiLmmse, "debug") && ...
        ~isempty(fieldnames(branchInternal.csiLs.debug)) && ~isempty(fieldnames(branchInternal.csiLmmse.debug))
    csiStruct = struct();
    csiStruct.Htrue = squeeze(branchInternal.csiLmmse.debug.Htrue(1, 1, :, :));
    csiStruct.Hls = squeeze(branchInternal.csiLs.debug.Hhat(1, 1, :, :));
    csiStruct.Hlmmse = squeeze(branchInternal.csiLmmse.debug.Hhat(1, 1, :, :));
    plot_csi_heatmaps(csiStruct, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "branch_csi_heatmaps.png"), ...
        "CSI Visualization");
end

summaryLines = {
    "# 路线 E 内部拆解"
    ""
    "- 推荐阅读顺序：先看检测器，再看估计器 BER/BLER/NMSE，再看 NMSE-BER 联动、编码对比，最后看组合热力图和 CSI 热图。"
    sprintf("- 组合热力图参考 SNR：`%g` dB", focusSnrDb)
    sprintf("- 星座图快照 SNR：门限附近 `%.2f` dB，更高 SNR `%.2f` dB", focusSnrDb, cleanConstellationSnrDb)
    ""};
write_text_file(fullfile(frameworkCfg.paths.auditDir, "branch_internal_summary.md"), summaryLines);
end

function focusSnrDb = choose_focus_snr(routeCompare, frameworkCfg, routeLabel)
routeResults = routeCompare.routes;
allLabels = string({routeResults.label});
idx = find(allLabels == string(routeLabel), 1, 'first');
if isempty(idx)
    focusSnrDb = frameworkCfg.common.referenceSnrDb;
    return;
end

routeData = routeResults(idx);
berVals = routeData.ber(:);
snrVals = routeData.snrDb(:);
targetBer = frameworkCfg.targets.ber(1);

validMask = berVals > 0;
if any(validMask)
    [~, bestIdx] = min(abs(log10(berVals(validMask)) - log10(targetBer)));
    validSnr = snrVals(validMask);
    focusSnrDb = validSnr(bestIdx);
else
    focusSnrDb = frameworkCfg.common.referenceSnrDb;
end
end

function cleanSnrDb = choose_clean_constellation_snr(routeCompare, frameworkCfg, routeLabel, focusSnrDb)
routeResults = routeCompare.routes;
allLabels = string({routeResults.label});
idx = find(allLabels == string(routeLabel), 1, 'first');
if isempty(idx)
    cleanSnrDb = focusSnrDb;
    return;
end

routeData = routeResults(idx);
snrVals = routeData.snrDb(:);
berVals = routeData.ber(:);

targetSnrDb = focusSnrDb + 4;
candidateMask = snrVals >= targetSnrDb;
if any(candidateMask)
    candidateSnr = snrVals(candidateMask);
    [~, bestIdx] = min(abs(candidateSnr - targetSnrDb));
    cleanSnrDb = candidateSnr(bestIdx);
    return;
end

positiveBerMask = snrVals > focusSnrDb & berVals > 0;
if any(positiveBerMask)
    candidateSnr = snrVals(positiveBerMask);
    cleanSnrDb = candidateSnr(end);
    return;
end

fallbackMask = snrVals > focusSnrDb;
if any(fallbackMask)
    candidateSnr = snrVals(fallbackMask);
    cleanSnrDb = candidateSnr(1);
else
    cleanSnrDb = max(focusSnrDb, frameworkCfg.common.referenceSnrDb);
end
end

function comboTable = build_combo_table(comboResults, refSnrDb)
numRow = numel(comboResults);
routeCol = strings(numRow, 1);
berCol = zeros(numRow, 1);
blerCol = zeros(numRow, 1);
nmseCol = zeros(numRow, 1);
for i = 1:numRow
    routeCol(i) = string(comboResults(i).label);
    berCol(i) = comboResults(i).ber(1);
    blerCol(i) = comboResults(i).bler(1);
    nmseCol(i) = comboResults(i).nmse(1);
end
comboTable = table(routeCol, repmat(refSnrDb, numRow, 1), berCol, blerCol, nmseCol, ...
    'VariableNames', {'Route', 'SNR_dB', 'BER', 'BLER', 'NMSE'});
end

function plot_combo_heatmap(comboTable, frameworkCfg, filePath, metricName, titleText)
estimatorOrder = {"Ideal", "LS", "LMMSE2D"};
detectorOrder = {"ZF", "MMSE"};
heatData = nan(numel(estimatorOrder), numel(detectorOrder));
for i = 1:numel(estimatorOrder)
    for j = 1:numel(detectorOrder)
        routeName = string(estimatorOrder{i}) + "-" + string(detectorOrder{j});
        rowIdx = find(comboTable.Route == routeName, 1, "first");
        if ~isempty(rowIdx)
            if strcmpi(metricName, "NMSE")
                heatData(i, j) = log10(max(comboTable.NMSE(rowIdx), 1e-8));
            else
                heatData(i, j) = log10(max(comboTable.BER(rowIdx), 1e-8));
            end
        end
    end
end

fig = figure("Visible", "off", "Color", "w", "Position", [100, 100, 620, 520]);
imagesc(heatData);
axis xy;
colormap(turbo(256));
cb = colorbar;
if strcmpi(metricName, "NMSE")
    ylabel(cb, "log10(NMSE)");
else
    ylabel(cb, "log10(BER)");
end
xlabel("Detector");
ylabel("Estimator");
title(titleText);
set(gca, "XTick", 1:numel(detectorOrder), "XTickLabel", detectorOrder, ...
    "YTick", 1:numel(estimatorOrder), "YTickLabel", estimatorOrder, ...
    "FontName", frameworkCfg.plot.fontName, "LineWidth", 1);
finalize_figure_export(fig, filePath, frameworkCfg);
end
