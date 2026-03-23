function incremental = run_incremental_compare(frameworkCfg, routeCompare)
if nargin < 1 || isempty(frameworkCfg)
    frameworkCfg = default_experiment_framework_config();
end
if nargin < 2 || isempty(routeCompare)
    routeCompare = run_route_compare(frameworkCfg);
end

pairs = {
    "A", "B", "Coding gain";
    "B", "C", "Soft-decision gain";
    "C", "D", "Stage transition";
    "D", "E", "Current-branch enhancement"};

incremental = struct();
incremental.pairs = pairs;
incremental.tables = cell(size(pairs, 1), 1);
summaryLines = {"# 增量对比总结", ""};

for i = 1:size(pairs, 1)
    leftRoute = pick_route(routeCompare.routes, pairs{i, 1});
    rightRoute = pick_route(routeCompare.routes, pairs{i, 2});
    pairResults = [leftRoute, rightRoute];

    tag = lower(sprintf("%s_vs_%s", pairs{i, 1}, pairs{i, 2}));
    plot_ber_curves(pairResults, frameworkCfg, ...
        fullfile(frameworkCfg.paths.figureDir, sprintf("%s_ber.png", tag)), ...
        sprintf("%s BER", pairs{i, 3}));
    plot_bler_curves(pairResults, frameworkCfg, ...
        fullfile(frameworkCfg.paths.figureDir, sprintf("%s_bler.png", tag)), ...
        sprintf("%s BLER", pairs{i, 3}));

    pairTable = build_pair_summary(leftRoute, rightRoute, frameworkCfg.targets.ber);
    incremental.tables{i} = pairTable;
    writetable(pairTable, fullfile(frameworkCfg.paths.tableDir, sprintf("%s_summary.csv", tag)));

    summaryLines{end + 1} = sprintf("## %s", pairs{i, 3}); %#ok<AGROW>
    summaryLines{end + 1} = sprintf("- 对比路线：%s vs %s", leftRoute.label, rightRoute.label); %#ok<AGROW>
    summaryLines{end + 1} = sprintf("- 简短结论：%s", pairTable.Summary(1)); %#ok<AGROW>
    summaryLines{end + 1} = ""; %#ok<AGROW>
end

write_text_file(fullfile(frameworkCfg.paths.auditDir, "incremental_compare_summary.md"), summaryLines);
plot_incremental_gain_heatmap(routeCompare.routes, pairs, frameworkCfg, ...
    fullfile(frameworkCfg.paths.figureDir, "incremental_gain_heatmap.png"), ...
    "Incremental Gain Heatmap");
save(fullfile(frameworkCfg.paths.rawDir, "incremental_compare_results.mat"), "incremental");
end

function route = pick_route(routeResults, routeLabel)
allLabels = string({routeResults.label});
idx = find(allLabels == string(routeLabel), 1, "first");
if isempty(idx)
    error('run_incremental_compare:MissingRoute', ...
        'Route "%s" was not found. Available routes: %s', ...
        char(string(routeLabel)), strjoin(cellstr(allLabels), ', '));
end
route = routeResults(idx);
end

function pairTable = build_pair_summary(leftRoute, rightRoute, targets)
leftTh = nan(1, numel(targets));
rightTh = nan(1, numel(targets));
for i = 1:numel(targets)
    leftTh(i) = interp_threshold_snr(leftRoute.snrDb, leftRoute.ber, targets(i));
    rightTh(i) = interp_threshold_snr(rightRoute.snrDb, rightRoute.ber, targets(i));
end

if string(leftRoute.label) == "C" && string(rightRoute.label) == "D"
    summaryText = sprintf("C 到 D 属于阶段切换，不宜按单步增益解读；当前门限差约为 %.2f dB，主要反映比较口径从理想基线转向真实工程链路。", ...
        leftTh(1) - rightTh(1));
else
    summaryText = sprintf("%s 相对 %s 在 BER=%.0e 处约提升 %.2f dB。", ...
        rightRoute.label, leftRoute.label, targets(1), leftTh(1) - rightTh(1));
end

pairTable = table(string(leftRoute.label), string(rightRoute.label), leftTh(1), rightTh(1), ...
    leftTh(1) - rightTh(1), string(summaryText), ...
    'VariableNames', {'LeftRoute', 'RightRoute', 'LeftThreshold', 'RightThreshold', 'Gain_dB', 'Summary'});
end
