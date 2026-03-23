function sensitivity = run_sensitivity_analysis(frameworkCfg, routeCompare)
if nargin < 1 || isempty(frameworkCfg)
    frameworkCfg = default_experiment_framework_config();
end
if nargin < 2 || isempty(routeCompare)
    routeCompare = run_route_compare(frameworkCfg);
end

baseRoute = pick_main_route(frameworkCfg, "E");
targetBer = frameworkCfg.targets.ber(1);
baselineThreshold = lookup_threshold(routeCompare.thresholdTable, "E", targetBer);
sensitivitySnrDb = build_sensitivity_snr_grid(baselineThreshold, frameworkCfg);

scenarioDefs = define_scenarios();
[baselineResult, baselineMeta] = run_case(baseRoute, struct(), "Baseline", "Baseline", NaN, sensitivitySnrDb, frameworkCfg);
results = baselineResult;
resultMeta = baselineMeta;

for i = 1:numel(scenarioDefs)
    scenario = scenarioDefs(i);
    for j = 1:numel(scenario.values)
        overrides = scenario.overrideFactory(scenario.values(j));
        [caseResult, caseMeta] = run_case(baseRoute, overrides, scenario.name, scenario.parameter, ...
            scenario.values(j), sensitivitySnrDb, frameworkCfg);
        results(end + 1) = caseResult; %#ok<AGROW>
        resultMeta(end + 1) = caseMeta; %#ok<AGROW>
    end
end

metricTable = build_sensitivity_metric_table(results, resultMeta);
thresholdTable = build_sensitivity_threshold_table(results, resultMeta, targetBer);
referenceTable = build_sensitivity_reference_table(metricTable, baselineMeta.referenceSnrDb);

sensitivity = struct();
sensitivity.route = "E";
sensitivity.targetBer = targetBer;
sensitivity.snrDb = sensitivitySnrDb;
sensitivity.results = results;
sensitivity.meta = resultMeta;
sensitivity.metricTable = metricTable;
sensitivity.thresholdTable = thresholdTable;
sensitivity.referenceTable = referenceTable;

save(fullfile(frameworkCfg.paths.rawDir, "sensitivity_results.mat"), "sensitivity");
writetable(metricTable, fullfile(frameworkCfg.paths.tableDir, "sensitivity_metrics.csv"));
writetable(thresholdTable, fullfile(frameworkCfg.paths.tableDir, "sensitivity_thresholds.csv"));
writetable(referenceTable, fullfile(frameworkCfg.paths.tableDir, "sensitivity_reference.csv"));
write_text_file(fullfile(frameworkCfg.paths.auditDir, "sensitivity_summary.md"), ...
    build_summary_lines(thresholdTable, referenceTable, targetBer, baselineMeta.referenceSnrDb));

plot_threshold_shift(thresholdTable, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "sensitivity_threshold_shift.png"), targetBer);
plot_reference_heatmap(referenceTable, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "sensitivity_reference_heatmap.png"), baselineMeta.referenceSnrDb);
end

function routeSpec = pick_main_route(frameworkCfg, routeLabel)
routes = get_route_catalog(frameworkCfg, "mainline");
labels = string({routes.label});
idx = find(labels == string(routeLabel), 1, "first");
if isempty(idx)
    error("run_sensitivity_analysis:MissingRoute", "Route %s was not found.", char(string(routeLabel)));
end
routeSpec = routes(idx);
end

function threshold = lookup_threshold(thresholdTable, routeLabel, targetBer)
threshold = NaN;
if abs(targetBer - 1e-2) < eps
    targetVar = "SNR_at_BER_1em02";
elseif abs(targetBer - 1e-3) < eps
    targetVar = "SNR_at_BER_1em03";
else
    targetVar = "";
end
rowIdx = find(string(thresholdTable.Route) == string(routeLabel), 1, "first");
if isempty(rowIdx)
    return;
end
if strlength(targetVar) > 0 && ismember(targetVar, thresholdTable.Properties.VariableNames)
    threshold = thresholdTable.(targetVar)(rowIdx);
end
end

function snrDb = build_sensitivity_snr_grid(baselineThreshold, frameworkCfg)
if ~isfinite(baselineThreshold)
    baselineThreshold = frameworkCfg.common.referenceSnrDb;
end
left = baselineThreshold - 2;
right = baselineThreshold + 2;
snrDb = left:frameworkCfg.snr.stepFine:right;
snrDb = unique([snrDb, baselineThreshold], "sorted");
snrDb = round(snrDb, 4);
end

function scenarios = define_scenarios()
scenarios = struct( ...
    "name", { ...
        "Pilot spacing sweep", ...
        "Delay spread sweep", ...
        "Mobility sweep", ...
        "Diagonal loading sweep"}, ...
    "parameter", { ...
        "PilotSpacing", ...
        "DelaySpread_ns", ...
        "SpeedKmh", ...
        "DiagLoading"}, ...
    "values", { ...
        [2, 4, 8], ...
        [100, 300, 900], ...
        [3, 30, 120], ...
        [1e-4, 1e-3, 1e-2]}, ...
    "overrideFactory", { ...
        @(v) struct("pilot", struct("spacing", v)), ...
        @(v) struct("channel", struct("delaySpread", v * 1e-9)), ...
        @(v) struct("channel", struct("speedKmh", v)), ...
        @(v) struct("estimation", struct("diagLoading", v))});
end

function [routeResult, meta] = run_case(baseRoute, overrides, scenarioName, parameterName, parameterValue, snrDb, frameworkCfg)
routeSpec = baseRoute;
routeSpec.simConfigOverrides = overrides;
routeSpec.id = matlab.lang.makeValidName(sprintf("E_%s_%s", scenarioName, format_value(parameterValue)));
routeSpec.label = format_case_label(parameterName, parameterValue);
routeSpec.name = sprintf("E sensitivity: %s", routeSpec.label);

routeResult = run_route_case(routeSpec, snrDb, frameworkCfg, "sensitivity");

meta = struct();
meta.scenario = string(scenarioName);
meta.parameter = string(parameterName);
meta.value = parameterValue;
meta.valueLabel = string(format_value(parameterValue));
meta.caseLabel = string(routeSpec.label);
meta.referenceSnrDb = mean(snrDb);
end

function label = format_case_label(parameterName, parameterValue)
if strcmpi(parameterName, "Baseline")
    label = "Baseline";
    return;
end
label = sprintf("%s=%s", char(string(parameterName)), format_value(parameterValue));
end

function valueText = format_value(value)
if ~isfinite(value)
    valueText = "baseline";
elseif abs(value) >= 100 || (abs(value) > 0 && abs(value) < 1e-2)
    valueText = sprintf("%.3g", value);
elseif abs(value - round(value)) < 1e-9
    valueText = sprintf("%.0f", value);
else
    valueText = sprintf("%.3f", value);
end
valueText = strrep(valueText, "+", "");
valueText = strrep(valueText, ".", "p");
end

function metricTable = build_sensitivity_metric_table(results, resultMeta)
rowCount = 0;
for i = 1:numel(results)
    rowCount = rowCount + numel(results(i).snrDb);
end

scenarioCol = strings(rowCount, 1);
parameterCol = strings(rowCount, 1);
caseCol = strings(rowCount, 1);
valueCol = nan(rowCount, 1);
snrCol = nan(rowCount, 1);
berCol = nan(rowCount, 1);
blerCol = nan(rowCount, 1);
nmseCol = nan(rowCount, 1);
runtimeCol = nan(rowCount, 1);
framesCol = nan(rowCount, 1);

idx = 0;
for i = 1:numel(results)
    meta = resultMeta(i);
    for j = 1:numel(results(i).snrDb)
        idx = idx + 1;
        scenarioCol(idx) = meta.scenario;
        parameterCol(idx) = meta.parameter;
        caseCol(idx) = meta.caseLabel;
        valueCol(idx) = meta.value;
        snrCol(idx) = results(i).snrDb(j);
        berCol(idx) = results(i).ber(j);
        blerCol(idx) = results(i).bler(j);
        nmseCol(idx) = results(i).nmse(j);
        runtimeCol(idx) = results(i).runtimeSec(j);
        framesCol(idx) = results(i).frames(j);
    end
end

metricTable = table(scenarioCol, parameterCol, caseCol, valueCol, snrCol, berCol, blerCol, nmseCol, runtimeCol, framesCol, ...
    "VariableNames", {"Scenario", "Parameter", "CaseLabel", "Value", "SNR_dB", "BER", "BLER", "NMSE", "RuntimeSec", "Frames"});
end

function thresholdTable = build_sensitivity_threshold_table(results, resultMeta, targetBer)
baselineThreshold = interp_threshold_snr(results(1).snrDb, results(1).ber, targetBer);
rowCount = numel(results);

scenarioCol = strings(rowCount, 1);
parameterCol = strings(rowCount, 1);
caseCol = strings(rowCount, 1);
valueCol = nan(rowCount, 1);
thresholdCol = nan(rowCount, 1);
shiftCol = nan(rowCount, 1);

for i = 1:numel(results)
    scenarioCol(i) = resultMeta(i).scenario;
    parameterCol(i) = resultMeta(i).parameter;
    caseCol(i) = resultMeta(i).caseLabel;
    valueCol(i) = resultMeta(i).value;
    thresholdCol(i) = interp_threshold_snr(results(i).snrDb, results(i).ber, targetBer);
    shiftCol(i) = thresholdCol(i) - baselineThreshold;
end

thresholdTable = table(scenarioCol, parameterCol, caseCol, valueCol, thresholdCol, shiftCol, ...
    "VariableNames", {"Scenario", "Parameter", "CaseLabel", "Value", "Threshold_dB", "ThresholdShift_dB"});
end

function referenceTable = build_sensitivity_reference_table(metricTable, referenceSnrDb)
uniqueCases = unique(metricTable.CaseLabel, "stable");
scenarioCol = strings(numel(uniqueCases), 1);
parameterCol = strings(numel(uniqueCases), 1);
caseCol = strings(numel(uniqueCases), 1);
valueCol = nan(numel(uniqueCases), 1);
berCol = nan(numel(uniqueCases), 1);
blerCol = nan(numel(uniqueCases), 1);
nmseCol = nan(numel(uniqueCases), 1);
runtimeCol = nan(numel(uniqueCases), 1);

for i = 1:numel(uniqueCases)
    mask = metricTable.CaseLabel == uniqueCases(i);
    caseRows = metricTable(mask, :);
    [~, idx] = min(abs(caseRows.SNR_dB - referenceSnrDb));
    row = caseRows(idx, :);
    scenarioCol(i) = row.Scenario;
    parameterCol(i) = row.Parameter;
    caseCol(i) = row.CaseLabel;
    valueCol(i) = row.Value;
    berCol(i) = row.BER;
    blerCol(i) = row.BLER;
    nmseCol(i) = row.NMSE;
    runtimeCol(i) = row.RuntimeSec;
end

referenceTable = table(scenarioCol, parameterCol, caseCol, valueCol, repmat(referenceSnrDb, numel(uniqueCases), 1), ...
    berCol, blerCol, nmseCol, runtimeCol, ...
    "VariableNames", {"Scenario", "Parameter", "CaseLabel", "Value", "ReferenceSNR_dB", "BER", "BLER", "NMSE", "RuntimeSec"});
end

function lines = build_summary_lines(thresholdTable, referenceTable, targetBer, referenceSnrDb)
nonBaselineMask = thresholdTable.CaseLabel ~= "Baseline";
shiftVals = thresholdTable.ThresholdShift_dB(nonBaselineMask);
berVals = referenceTable.BER(referenceTable.CaseLabel ~= "Baseline");
nmseVals = referenceTable.NMSE(referenceTable.CaseLabel ~= "Baseline");
shiftVals = shiftVals(isfinite(shiftVals));
berVals = berVals(isfinite(berVals));
nmseVals = nmseVals(isfinite(nmseVals));

if isempty(shiftVals)
    shiftVals = NaN;
end
if isempty(berVals)
    berVals = NaN;
end
if isempty(nmseVals)
    nmseVals = NaN;
end

lines = {
    "# Sensitivity Summary"
    ""
    sprintf("- Target BER threshold: %.0e", targetBer)
    sprintf("- Reference SNR for robustness snapshots: %.2f dB", referenceSnrDb)
    sprintf("- Non-baseline cases exported: %d", sum(nonBaselineMask))
    sprintf("- Threshold shift range: [%.3f, %.3f] dB", min(shiftVals), max(shiftVals))
    sprintf("- Reference BER range: [%.3e, %.3e]", min(berVals), max(berVals))
    sprintf("- Reference NMSE range: [%.3e, %.3e]", min(nmseVals), max(nmseVals))
    ""
    "- Use `sensitivity_thresholds.csv` for threshold-shift storytelling."
    "- Use `sensitivity_reference.csv` for robustness heatmaps at the reference SNR."
    };
end

function plot_threshold_shift(thresholdTable, frameworkCfg, filePath, targetBer)
plotTable = thresholdTable(thresholdTable.CaseLabel ~= "Baseline", :);
if isempty(plotTable)
    return;
end

fig = figure("Visible", "off", "Color", "w", "Position", [100, 100, 1080, 520]);
bar(categorical(cellstr(plotTable.CaseLabel)), plotTable.ThresholdShift_dB, "FaceColor", [0.18, 0.45, 0.78]);
grid on;
grid minor;
yline(0, "--", "Color", [0.25, 0.25, 0.25], "LineWidth", 1);
xlabel("Sensitivity case", "FontWeight", "bold");
ylabel("Threshold shift / dB", "FontWeight", "bold");
title(sprintf("E-route sensitivity around BER = %.0e", targetBer), "FontWeight", "bold");
set(gca, "FontName", frameworkCfg.plot.fontName, "LineWidth", 1);
xtickangle(30);
finalize_figure_export(fig, filePath, frameworkCfg);
end

function plot_reference_heatmap(referenceTable, frameworkCfg, filePath, referenceSnrDb)
caseRows = referenceTable(referenceTable.CaseLabel ~= "Baseline", :);
if isempty(caseRows)
    return;
end

caseRows = sortrows(caseRows, {"Parameter", "Value"});
heatData = [
    log10(max(caseRows.BER.', 1e-8));
    log10(max(caseRows.BLER.', 1e-8));
    log10(max(caseRows.NMSE.', 1e-8))];

fig = figure("Visible", "off", "Color", "w", "Position", [100, 100, 920, 520]);
imagesc(heatData);
axis xy;
colormap(turbo(256));
cb = colorbar;
ylabel(cb, "log10(metric)");
xlabel("Sensitivity case", "FontWeight", "bold");
ylabel("Metric", "FontWeight", "bold");
title(sprintf("Sensitivity reference heatmap at %.2f dB", referenceSnrDb), "FontWeight", "bold");
set(gca, "XTick", 1:height(caseRows), "XTickLabel", cellstr(caseRows.CaseLabel), ...
    "YTick", 1:3, "YTickLabel", {"BER", "BLER", "NMSE"}, ...
    "FontName", frameworkCfg.plot.fontName, "LineWidth", 1);
xtickangle(30);
finalize_figure_export(fig, filePath, frameworkCfg);
end
