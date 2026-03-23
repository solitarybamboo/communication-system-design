function exportInfo = export_plot_data(frameworkCfg, routeCompare, incremental, mainInternal, branchInternal, sensitivity)
if nargin < 1 || isempty(frameworkCfg)
    frameworkCfg = default_experiment_framework_config();
end

ensure_dir(frameworkCfg.paths.plotDataDir);

manifest = cell2table(cell(0, 3), ...
    'VariableNames', {'Figure', 'DataFile', 'Description'});

routeMetrics = routeCompare.metricTable;
routeThresholds = routeCompare.thresholdTable;
routeRuntime = routeCompare.runtimeTable;

[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "pretty_abc_ber.png", "pretty_abc_ber.csv", ...
    routeMetrics(ismember(string(routeMetrics.Route), ["A", "B", "C"]), :), ...
    "A/B/C BER curves for the presentation figure.");

abcThresholds = routeThresholds(ismember(string(routeThresholds.Route), ["A", "B", "C"]), :);
abcGainBreakdown = build_incremental_gain_table(incremental, ["A", "B"; "B", "C"]);
[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "pretty_abc_gain.png", "pretty_abc_gain_thresholds.csv", abcThresholds, ...
    "A/B/C threshold points used by the gain decomposition figure.");
[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "pretty_abc_gain.png", "pretty_abc_gain_breakdown.csv", abcGainBreakdown, ...
    "Incremental gains for A->B and B->C.");

[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "pretty_de_ber.png", "pretty_de_ber.csv", ...
    routeMetrics(ismember(string(routeMetrics.Route), ["D", "E"]), :), ...
    "D/E BER curves for the presentation figure.");

deSummary = innerjoin( ...
    routeThresholds(ismember(string(routeThresholds.Route), ["D", "E"]), :), ...
    routeRuntime(ismember(string(routeRuntime.Route), ["D", "E"]), :), ...
    "Keys", "Route");
[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "pretty_de_summary.png", "pretty_de_summary.csv", deSummary, ...
    "Threshold/runtime comparison for D and E.");

[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "c_vs_d_ber.png", "c_vs_d_ber.csv", ...
    routeMetrics(ismember(string(routeMetrics.Route), ["C", "D"]), :), ...
    "C/D BER comparison data.");
[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "c_vs_d_bler.png", "c_vs_d_bler.csv", ...
    routeMetrics(ismember(string(routeMetrics.Route), ["C", "D"]), :), ...
    "C/D BLER comparison data.");

[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "pretty_estimator_overview_cn.png", "pretty_estimator_overview_cn.csv", ...
    branchInternal.estimatorMetricTable, ...
    "Estimator BER/NMSE data used by the Chinese overview figure.");

[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "pretty_threshold_story.png", "pretty_threshold_story.csv", ...
    build_threshold_story_table(routeThresholds), ...
    "Threshold storyline table with gains versus previous route and route A.");

[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "branch_coding_ber.png", "branch_coding_ber.csv", ...
    branchInternal.codingMetricTable, ...
    "Branch coding BER data.");
[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "branch_coding_bler.png", "branch_coding_bler.csv", ...
    branchInternal.codingMetricTable, ...
    "Branch coding BLER data.");

[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "branch_detector_ber.png", "branch_detector_ber.csv", ...
    branchInternal.detectorMetricTable, ...
    "Branch detector BER data.");
[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "branch_detector_bler.png", "branch_detector_bler.csv", ...
    branchInternal.detectorMetricTable, ...
    "Branch detector BLER data.");

[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "branch_estimator_ber.png", "branch_estimator_ber.csv", ...
    branchInternal.estimatorMetricTable, ...
    "Branch estimator BER data.");
[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "branch_estimator_bler.png", "branch_estimator_bler.csv", ...
    branchInternal.estimatorMetricTable, ...
    "Branch estimator BLER data.");
[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "branch_estimator_nmse.png", "branch_estimator_nmse.csv", ...
    branchInternal.estimatorMetricTable, ...
    "Branch estimator NMSE data.");

routeHeatmapTable = routeMetrics;
routeHeatmapTable.Log10BER = log10(max(routeHeatmapTable.BER, 1e-8));
[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "route_compare_heatmap.png", "route_compare_heatmap.csv", routeHeatmapTable, ...
    "Route-compare heatmap source data in long format.");

csiHeatmapTable = build_csi_heatmap_table(branchInternal);
if ~isempty(csiHeatmapTable)
    [manifest] = write_named_table( ...
        frameworkCfg, manifest, ...
        "branch_csi_heatmaps.png", "branch_csi_heatmaps.csv", csiHeatmapTable, ...
        "Long-format CSI heatmap data for true/LS/LMMSE/error maps.");
end

comboHeatmapTable = build_combo_heatmap_long_table(branchInternal.comboTable);
[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "branch_combo_heatmap.png", "branch_combo_heatmap.csv", comboHeatmapTable, ...
    "Estimator-detector BER heatmap data.");
[manifest] = write_named_table( ...
    frameworkCfg, manifest, ...
    "branch_combo_nmse_heatmap.png", "branch_combo_nmse_heatmap.csv", comboHeatmapTable, ...
    "Estimator-detector NMSE heatmap data.");

if nargin >= 6 && ~isempty(sensitivity) && isstruct(sensitivity) && isfield(sensitivity, "metricTable")
    [manifest] = write_named_table( ...
        frameworkCfg, manifest, ...
        "sensitivity_threshold_shift.png", "sensitivity_curves.csv", sensitivity.metricTable, ...
        "All sensitivity sweep curves.");
    [manifest] = write_named_table( ...
        frameworkCfg, manifest, ...
        "sensitivity_threshold_shift.png", "sensitivity_thresholds.csv", sensitivity.thresholdTable, ...
        "Threshold shifts for robustness analysis.");
    [manifest] = write_named_table( ...
        frameworkCfg, manifest, ...
        "sensitivity_reference_heatmap.png", "sensitivity_reference.csv", sensitivity.referenceTable, ...
        "Reference-SNR snapshot for robustness heatmaps.");
end

try
    satelliteProfile = build_satellite_profile_table(branchInternal);
    [manifest] = write_named_table( ...
        frameworkCfg, manifest, ...
        "satellite_channel_profile.png", "satellite_channel_profile.csv", satelliteProfile, ...
        "Satellite/supporting plot data describing the default channel profile.");
    plot_satellite_profile(satelliteProfile, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "satellite_channel_profile.png"));
catch satelliteErr
    warning("export_plot_data:SatelliteProfileSkipped", ...
        "Satellite profile export was skipped: %s", satelliteErr.message);
end

writetable(manifest, fullfile(frameworkCfg.paths.plotDataDir, "plot_manifest.csv"));

exportInfo = struct();
exportInfo.manifest = manifest;
exportInfo.outputDir = frameworkCfg.paths.plotDataDir;
exportInfo.mainInternal = mainInternal;
end

function manifest = write_named_table(frameworkCfg, manifest, figureName, dataFile, tableData, description)
writetable(tableData, fullfile(frameworkCfg.paths.plotDataDir, dataFile));
newRow = cell2table({char(string(figureName)), char(string(dataFile)), char(string(description))}, ...
    'VariableNames', manifest.Properties.VariableNames);
manifest = [manifest; newRow];
end

function gainTable = build_incremental_gain_table(incremental, requestedPairs)
matchedRows = cell(0, 1);

for i = 1:size(requestedPairs, 1)
    for j = 1:numel(incremental.tables)
        tbl = incremental.tables{j};
        if isempty(tbl)
            continue;
        end
        if tbl.LeftRoute(1) == string(requestedPairs(i, 1)) && tbl.RightRoute(1) == string(requestedPairs(i, 2))
            matchedRows{end + 1, 1} = tbl(:, ["LeftRoute", "RightRoute", "Gain_dB", "Summary"]); %#ok<AGROW>
            break;
        end
    end
end

if isempty(matchedRows)
    gainTable = table(cell(0, 1), cell(0, 1), zeros(0, 1), cell(0, 1), ...
        'VariableNames', {'LeftRoute', 'RightRoute', 'Gain_dB', 'Summary'});
else
    gainTable = vertcat(matchedRows{:});
end
end

function thresholdStory = build_threshold_story_table(thresholdTable)
targetVars = thresholdTable.Properties.VariableNames(2:end);
subTables = cell(numel(targetVars), 1);

for j = 1:numel(targetVars)
    snrVals = double(thresholdTable.(targetVars{j})(:));
    numRows = numel(snrVals);
    baseVal = snrVals(1);

    subTable = thresholdTable(:, "Route");
    subTable.Target = repmat(string(targetVars{j}), numRows, 1);
    subTable.Threshold_dB = snrVals;
    subTable.Gain_vs_Previous_dB = [NaN; snrVals(1:end - 1) - snrVals(2:end)];
    subTable.Gain_vs_A_dB = baseVal - snrVals;
    subTables{j} = subTable;
end

thresholdStory = vertcat(subTables{:});
end

function comboLong = build_combo_heatmap_long_table(comboTable)
estimatorCol = strings(height(comboTable), 1);
detectorCol = strings(height(comboTable), 1);
for i = 1:height(comboTable)
    parts = split(string(comboTable.Route(i)), "-");
    estimatorCol(i) = parts(1);
    detectorCol(i) = parts(2);
end

comboLong = comboTable;
comboLong.Estimator = estimatorCol(:);
comboLong.Detector = detectorCol(:);
comboLong.Log10BER = log10(max(comboLong.BER(:), 1e-8));
comboLong.Log10NMSE = log10(max(comboLong.NMSE(:), 1e-8));
end

function csiHeatmapTable = build_csi_heatmap_table(branchInternal)
csiHeatmapTable = table();
if ~isfield(branchInternal, "csiLs") || ~isfield(branchInternal, "csiLmmse")
    return;
end
if ~isfield(branchInternal.csiLs, "debug") || ~isfield(branchInternal.csiLmmse, "debug")
    return;
end

lsDebug = branchInternal.csiLs.debug;
lmmseDebug = branchInternal.csiLmmse.debug;
requiredFields = {"Hhat"};
if isempty(fieldnames(lsDebug)) || isempty(fieldnames(lmmseDebug)) || ~all(isfield(lsDebug, requiredFields)) || ~all(isfield(lmmseDebug, requiredFields))
    return;
end

if isfield(lmmseDebug, "Htrue")
    hTrue = squeeze(lmmseDebug.Htrue(1, 1, :, :));
else
    hTrue = [];
end
if isfield(lsDebug, "Hhat")
    hLs = squeeze(lsDebug.Hhat(1, 1, :, :));
else
    hLs = [];
end
if isfield(lmmseDebug, "Hhat")
    hLmmse = squeeze(lmmseDebug.Hhat(1, 1, :, :));
else
    hLmmse = [];
end

tables = [];
if ~isempty(hTrue)
    tables = matrix_to_long_table(abs(hTrue), "Htrue");
end
if ~isempty(hLs)
    tables = append_long_table(tables, matrix_to_long_table(abs(hLs), "Hls"));
end
if ~isempty(hLmmse)
    tables = append_long_table(tables, matrix_to_long_table(abs(hLmmse), "Hlmmse"));
end
if ~isempty(hTrue) && ~isempty(hLmmse)
    tables = append_long_table(tables, matrix_to_long_table(abs(hLmmse - hTrue), "ErrorAbs"));
end
if ~isempty(tables)
    tables.Log10Value = log10(max(tables.Value, 1e-8));
end
csiHeatmapTable = tables;
end

function outTable = append_long_table(baseTable, addTable)
if isempty(baseTable)
    outTable = addTable;
else
    outTable = [baseTable; addTable];
end
end

function longTable = matrix_to_long_table(matrixData, sourceName)
[numRow, numCol] = size(matrixData);
sourceCol = strings(numRow * numCol, 1);
rowCol = zeros(numRow * numCol, 1);
colCol = zeros(numRow * numCol, 1);
valueCol = zeros(numRow * numCol, 1);

idx = 0;
for r = 1:numRow
    for c = 1:numCol
        idx = idx + 1;
        sourceCol(idx) = string(sourceName);
        rowCol(idx) = r;
        colCol(idx) = c;
        valueCol(idx) = matrixData(r, c);
    end
end

longTable = table(sourceCol(:), rowCol(:), colCol(:), valueCol(:), ...
    "VariableNames", {"Source", "Row", "Col", "Value"});
end

function satelliteTable = build_satellite_profile_table(branchInternal)
cfg = default_sim_config();
pathDelays = cfg.channel.pathDelays(:);
averagePathGains = cfg.channel.averagePathGains(:);
pathPowerLinear = nan(numel(pathDelays), 1);

if isfield(branchInternal, "csiLmmse") && isfield(branchInternal.csiLmmse, "debug") && ...
        isfield(branchInternal.csiLmmse.debug, "chanMeta") && isfield(branchInternal.csiLmmse.debug.chanMeta, "pathGains")
    pathGains = branchInternal.csiLmmse.debug.chanMeta.pathGains;
    pathPowerLinear = estimate_mean_path_power(pathGains, numel(pathDelays));
end

commonLen = max([numel(pathDelays), numel(averagePathGains), numel(pathPowerLinear)]);
if commonLen <= 0
    satelliteTable = table(zeros(0, 1), zeros(0, 1), zeros(0, 1), zeros(0, 1), ...
        "VariableNames", {"PathIndex", "PathDelay_ns", "AverageGain_dB", "MeanPathPower"});
    return;
end

pathIndex = reshape((1:commonLen).', [], 1);
pathDelayNs = fit_column_length(pathDelays * 1e9, commonLen, NaN);
averageGainDb = fit_column_length(averagePathGains, commonLen, NaN);
meanPathPower = fit_column_length(pathPowerLinear, commonLen, NaN);

satelliteTable = table('Size', [commonLen, 4], ...
    'VariableTypes', {'double', 'double', 'double', 'double'}, ...
    'VariableNames', {'PathIndex', 'PathDelay_ns', 'AverageGain_dB', 'MeanPathPower'});
satelliteTable.PathIndex = pathIndex(:);
satelliteTable.PathDelay_ns = pathDelayNs(:);
satelliteTable.AverageGain_dB = averageGainDb(:);
satelliteTable.MeanPathPower = meanPathPower(:);
end

function pathPowerLinear = estimate_mean_path_power(pathGains, numPaths)
pathPowerLinear = nan(numPaths, 1);
gainSize = size(pathGains);
pathDim = find(gainSize == numPaths, 1, "first");
if isempty(pathDim)
    return;
end

permuteOrder = [pathDim, setdiff(1:ndims(pathGains), pathDim, "stable")];
pathPower = abs(permute(pathGains, permuteOrder)).^2;
pathPower = reshape(pathPower, numPaths, []);
pathPowerLinear = mean(pathPower, 2);
end

function outCol = fit_column_length(values, targetLen, fillValue)
if nargin < 3
    fillValue = NaN;
end

outCol = repmat(fillValue, targetLen, 1);
if targetLen <= 0
    outCol = zeros(0, 1);
    return;
end

values = values(:);
copyLen = min(numel(values), targetLen);
if copyLen > 0
    outCol(1:copyLen) = values(1:copyLen);
end
end

function plot_satellite_profile(satelliteTable, frameworkCfg, filePath)
if isempty(satelliteTable)
    return;
end

fig = figure("Visible", "off", "Color", "w", "Position", [100, 100, 900, 520]);
yyaxis left;
stem(satelliteTable.PathDelay_ns, satelliteTable.AverageGain_dB, "filled", "LineWidth", 1.5, ...
    "Color", [0.16, 0.42, 0.74], "MarkerSize", 6);
ylabel("Average path gain / dB", "FontWeight", "bold");

yyaxis right;
pathPower = satelliteTable.MeanPathPower;
if all(~isfinite(pathPower))
    pathPower = 10.^(satelliteTable.AverageGain_dB / 10);
end
plot(satelliteTable.PathDelay_ns, pathPower, "-o", "LineWidth", 1.8, ...
    "Color", [0.85, 0.33, 0.10], "MarkerFaceColor", [0.85, 0.33, 0.10]);
ylabel("Mean path power", "FontWeight", "bold");

grid on;
grid minor;
xlabel("Path delay / ns", "FontWeight", "bold");
title("Satellite Channel Profile", "FontWeight", "bold");
set(gca, "FontName", frameworkCfg.plot.fontName, "LineWidth", 1);
finalize_figure_export(fig, filePath, frameworkCfg);
end
