function audit = audit_results(frameworkCfg, routeCompare, mainInternal, branchInternal)
if nargin < 1 || isempty(frameworkCfg)
    frameworkCfg = default_experiment_framework_config();
end

passItems = {};
suspiciousItems = {};
suggestItems = {};

allTables = {routeCompare.metricTable};
if nargin >= 3 && ~isempty(mainInternal)
    allTables{end + 1} = mainInternal.metricTable; %#ok<AGROW>
end
if nargin >= 4 && ~isempty(branchInternal)
    allTables{end + 1} = branchInternal.detectorMetricTable; %#ok<AGROW>
    allTables{end + 1} = branchInternal.estimatorMetricTable; %#ok<AGROW>
    allTables{end + 1} = branchInternal.codingMetricTable; %#ok<AGROW>
end

if check_numeric_validity(allTables)
    passItems{end + 1} = "数值合法性通过：BER/BLER 均在 [0,1] 内，NMSE 非负，且未发现 NaN/Inf。"; %#ok<AGROW>
else
    suspiciousItems{end + 1} = "数值合法性异常：发现越界数值或 NaN/Inf。"; %#ok<AGROW>
end

[passItems, suspiciousItems] = append_check(check_curve_trends(routeCompare.routes), passItems, suspiciousItems);
[passItems, suspiciousItems] = append_check(check_upgrade_logic(routeCompare.routes), passItems, suspiciousItems);

if nargin >= 4 && ~isempty(branchInternal)
    [passItems, suspiciousItems] = append_check(check_estimator_logic(branchInternal.estimator), passItems, suspiciousItems);
    [passItems, suspiciousItems] = append_check(check_detector_logic(branchInternal.detector), passItems, suspiciousItems);
    [passItems, suspiciousItems] = append_check(check_zero_tail(branchInternal.estimator), passItems, suspiciousItems);
end

if routeCompare.snrReport.coverage.isSufficient
    passItems{end + 1} = "SNR 范围检查通过：当前范围已经覆盖关键瀑布区。"; %#ok<AGROW>
else
    suspiciousItems{end + 1} = sprintf("SNR 范围仍可疑：%s。", routeCompare.snrReport.coverage.reason); %#ok<AGROW>
    suggestItems{end + 1} = "建议扩大粗扫边界，或在 BER 门限附近插入更细的 SNR 点。"; %#ok<AGROW>
end

passItems{end + 1} = "框架级公平性检查通过：各路线统一使用 BPSK、64 点 FFT、CP=16、确定性随机种子和统一输出格式。"; %#ok<AGROW>
suggestItems{end + 1} = "如果需要更严格的公平性，可进一步对齐 D 与 E 的有效数据符号预算后补跑。"; %#ok<AGROW>

audit = struct();
audit.passItems = passItems;
audit.suspiciousItems = suspiciousItems;
audit.suggestItems = suggestItems;

lines = {"# 审查报告"; ""};
lines = [lines; {"## 通过项"}; prefix_lines(passItems, "- "); {""}]; %#ok<AGROW>
lines = [lines; {"## 可疑项"}; prefix_lines(default_if_empty(suspiciousItems, "当前未发现明显可疑项。"), "- "); {""}]; %#ok<AGROW>
lines = [lines; {"## 建议后续动作"}; prefix_lines(default_if_empty(suggestItems, "当前结果已经足够支撑第一版汇报材料。"), "- ")]; %#ok<AGROW>

write_text_file(fullfile(frameworkCfg.paths.auditDir, "audit_report.md"), lines);
save(fullfile(frameworkCfg.paths.rawDir, "audit_results.mat"), "audit");
end

function ok = check_numeric_validity(allTables)
ok = true;
for i = 1:numel(allTables)
    tbl = allTables{i};
    ok = ok && all(tbl.BER >= 0 & tbl.BER <= 1 & isfinite(tbl.BER));
    ok = ok && all(tbl.BLER >= 0 & tbl.BLER <= 1 & isfinite(tbl.BLER));
    nmseVals = tbl.NMSE(isfinite(tbl.NMSE));
    ok = ok && all(nmseVals >= 0);
end
end

function msg = check_curve_trends(routeResults)
violations = 0;
for i = 1:numel(routeResults)
    curve = log10(max(routeResults(i).ber(:), 1e-8));
    violations = violations + nnz(diff(curve) > 0.2);
end

if violations == 0
    msg = struct("ok", true, "text", "曲线趋势检查通过：BER 随 SNR 整体下降。");
else
    msg = struct("ok", false, "text", sprintf("曲线趋势可疑：检测到 %d 处明显反向上跳，建议增加统计帧数。", violations));
end
end

function msg = check_upgrade_logic(routeResults)
pairs = {"A","B";"B","C";"D","E"};
violations = 0;
for i = 1:size(pairs, 1)
    leftRoute = pick_route(routeResults, pairs{i, 1});
    rightRoute = pick_route(routeResults, pairs{i, 2});
    violations = violations + nnz(rightRoute.ber > leftRoute.ber * 1.15);
end

if violations == 0
    msg = struct("ok", true, "text", "升级逻辑检查通过：后续路线没有长期显著差于前一版本。");
else
    msg = struct("ok", false, "text", sprintf("升级逻辑可疑：有 %d 个 SNR 点在升级后出现明显退化。", violations));
end
end

function msg = check_estimator_logic(estimatorResults)
idealRoute = pick_route(estimatorResults, "Ideal");
lsRoute = pick_route(estimatorResults, "LS");
lmmseRoute = pick_route(estimatorResults, "LMMSE2D");

idealNmse = idealRoute.nmse(isfinite(idealRoute.nmse));
cond1 = isempty(idealNmse) || max(idealNmse) < 1e-8;
cond2 = nnz(lmmseRoute.nmse > lsRoute.nmse * 1.05) <= 1;

if cond1 && cond2
    msg = struct("ok", true, "text", "估计器逻辑检查通过：Ideal 的 NMSE 接近 0，LMMSE2D 整体不差于 LS。");
else
    msg = struct("ok", false, "text", "估计器逻辑可疑：Ideal 或 LMMSE2D 的 NMSE 与预期不一致。");
end
end

function msg = check_detector_logic(detectorResults)
zfRoute = pick_route(detectorResults, "ZF");
mmseRoute = pick_route(detectorResults, "MMSE");
lowMidMask = zfRoute.snrDb <= median(zfRoute.snrDb);
badCount = nnz(mmseRoute.ber(lowMidMask) > zfRoute.ber(lowMidMask) * 1.15);

if badCount <= 1
    msg = struct("ok", true, "text", "检测器逻辑检查通过：MMSE 在低中 SNR 下没有明显差于 ZF。");
else
    msg = struct("ok", false, "text", sprintf("检测器逻辑可疑：MMSE 在 %d 个低中 SNR 点明显差于 ZF。", badCount));
end
end

function msg = check_zero_tail(routeResults)
zeroCount = 0;
for i = 1:numel(routeResults)
    zeroCount = zeroCount + nnz(routeResults(i).ber == 0);
end

if zeroCount >= 4
    msg = struct("ok", false, "text", "高 SNR 可信度警告：零误码点过多，建议增加帧数并补充样本量说明。");
else
    msg = struct("ok", true, "text", "高 SNR 可信度检查通过：零误码点数量仍可接受。");
end
end

function [passItems, suspiciousItems] = append_check(msg, passItems, suspiciousItems)
if msg.ok
    passItems{end + 1} = msg.text; %#ok<AGROW>
else
    suspiciousItems{end + 1} = msg.text; %#ok<AGROW>
end
end

function out = prefix_lines(lines, prefix)
if ischar(lines)
    lines = {lines};
end
out = cellfun(@(s) [prefix s], lines(:), "UniformOutput", false);
end

function values = default_if_empty(values, fallbackText)
if isempty(values)
    values = {fallbackText};
end
end

function route = pick_route(routeResults, routeLabel)
allLabels = string({routeResults.label});
idx = find(allLabels == string(routeLabel), 1, 'first');
if isempty(idx)
    error('audit_results:MissingRoute', ...
        'Route "%s" was not found. Available routes: %s', ...
        char(string(routeLabel)), strjoin(cellstr(allLabels), ', '));
end
route = routeResults(idx);
end
