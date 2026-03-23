function version_audit_summarize(auditRoot)
% Aggregate per-version audit outputs into comparison tables and a report.

if nargin ~= 1
    error('version_audit_summarize requires auditRoot.');
end

workspaceRoot = fileparts(mfilename('fullpath'));
auditRoot = char(string(auditRoot));
versions = {'baseline_8281cb3', 'enhanced_84cd69e', 'current_workspace'};

allMetrics = table();
allDiagnostics = table();
for i = 1:numel(versions)
    metricsPath = fullfile(auditRoot, [versions{i} '_metrics.csv']);
    diagnosticsPath = fullfile(auditRoot, [versions{i} '_diagnostics.csv']);

    if ~isfile(metricsPath)
        error('Missing metrics file: %s', metricsPath);
    end
    if ~isfile(diagnosticsPath)
        error('Missing diagnostics file: %s', diagnosticsPath);
    end

    allMetrics = [allMetrics; readtable(metricsPath)]; %#ok<AGROW>
    allDiagnostics = [allDiagnostics; readtable(diagnosticsPath)]; %#ok<AGROW>
end

allMetrics = sortrows(allMetrics, {'VersionKey', 'Stage', 'Case', 'SNR_dB'});
allDiagnostics = sortrows(allDiagnostics, {'VersionKey', 'Diagnostic'});

writetable(allMetrics, fullfile(auditRoot, 'combined_metrics.csv'));
writetable(allDiagnostics, fullfile(auditRoot, 'combined_diagnostics.csv'));

keyPointTable = build_key_point_table(allMetrics);
writetable(keyPointTable, fullfile(auditRoot, 'key_points.csv'));

comparisonTable = build_pairwise_comparison_table(allMetrics);
writetable(comparisonTable, fullfile(auditRoot, 'pairwise_comparisons.csv'));

structureTable = build_structure_table(workspaceRoot, auditRoot);
writetable(structureTable, fullfile(auditRoot, 'structure_features.csv'));

logicTable = build_logic_table(allMetrics, allDiagnostics);
writetable(logicTable, fullfile(auditRoot, 'logic_checks.csv'));

stalenessTable = build_staleness_table(workspaceRoot, allMetrics);
writetable(stalenessTable, fullfile(auditRoot, 'staleness_check.csv'));

write_report(auditRoot, keyPointTable, comparisonTable, structureTable, logicTable, stalenessTable);
end

function keyPointTable = build_key_point_table(allMetrics)
formalMetrics = allMetrics(strcmp(allMetrics.Stage, "formal"), :);

rows = repmat(struct( ...
    'VersionKey', "", ...
    'Case', "", ...
    'BER_4dB', NaN, ...
    'BER_10dB', NaN, ...
    'BLER_4dB', NaN, ...
    'BLER_10dB', NaN, ...
    'NMSE_4dB', NaN, ...
    'NMSE_10dB', NaN), 0, 1);

groupKeys = unique(formalMetrics(:, {'VersionKey', 'Case'}), 'rows');
for i = 1:height(groupKeys)
    versionKey = groupKeys.VersionKey(i);
    caseName = groupKeys.Case(i);
    caseRows = formalMetrics(strcmp(formalMetrics.VersionKey, versionKey) & strcmp(formalMetrics.Case, caseName), :);

    row = struct();
    row.VersionKey = versionKey;
    row.Case = caseName;
    row.BER_4dB = metric_at_snr(caseRows, 'BER', 4);
    row.BER_10dB = metric_at_snr(caseRows, 'BER', 10);
    row.BLER_4dB = metric_at_snr(caseRows, 'BLER', 4);
    row.BLER_10dB = metric_at_snr(caseRows, 'BLER', 10);
    row.NMSE_4dB = metric_at_snr(caseRows, 'NMSE', 4);
    row.NMSE_10dB = metric_at_snr(caseRows, 'NMSE', 10);
    rows(end + 1, 1) = row; %#ok<AGROW>
end

keyPointTable = struct2table(rows);
keyPointTable = sortrows(keyPointTable, {'VersionKey', 'Case'});
end

function comparisonTable = build_pairwise_comparison_table(allMetrics)
formalMetrics = allMetrics(strcmp(allMetrics.Stage, "formal"), :);

pairSpecs = {
    'baseline_8281cb3', 'Coded-Soft', 'enhanced_84cd69e', 'Coded-Soft-Ideal-MMSE', 'baseline_vs_enhanced_ideal'
    'baseline_8281cb3', 'Coded-Soft', 'current_workspace', 'Conv-Ideal-MMSE-Audit', 'baseline_vs_current_conv_ideal'
    'enhanced_84cd69e', 'Coded-Soft-LS-MMSE', 'current_workspace', 'Baseline-Conv-LS-MMSE', 'enhanced_vs_current_ls_conv'
    'current_workspace', 'Baseline-Conv-LS-MMSE', 'current_workspace', 'NRLDPC-LS-MMSE', 'current_conv_vs_current_nrldpc_ls'
    'current_workspace', 'NRLDPC-LS-MMSE', 'current_workspace', 'NRLDPC-LMMSE2D-MMSE', 'current_ls_vs_current_lmmse2d'
};

rows = repmat(struct( ...
    'ComparisonKey', "", ...
    'SNR_dB', 0, ...
    'LeftVersion', "", ...
    'LeftCase', "", ...
    'LeftBER', NaN, ...
    'RightVersion', "", ...
    'RightCase', "", ...
    'RightBER', NaN, ...
    'BER_Delta_RightMinusLeft', NaN), 0, 1);

for ipair = 1:size(pairSpecs, 1)
    leftVersion = pairSpecs{ipair, 1};
    leftCase = pairSpecs{ipair, 2};
    rightVersion = pairSpecs{ipair, 3};
    rightCase = pairSpecs{ipair, 4};
    comparisonKey = pairSpecs{ipair, 5};

    leftRows = subset_case(formalMetrics, leftVersion, leftCase);
    rightRows = subset_case(formalMetrics, rightVersion, rightCase);
    snrList = intersect(leftRows.SNR_dB, rightRows.SNR_dB);
    for isnr = 1:numel(snrList)
        snrValue = snrList(isnr);
        leftBer = metric_at_snr(leftRows, 'BER', snrValue);
        rightBer = metric_at_snr(rightRows, 'BER', snrValue);

        row = struct();
        row.ComparisonKey = string(comparisonKey);
        row.SNR_dB = snrValue;
        row.LeftVersion = string(leftVersion);
        row.LeftCase = string(leftCase);
        row.LeftBER = leftBer;
        row.RightVersion = string(rightVersion);
        row.RightCase = string(rightCase);
        row.RightBER = rightBer;
        row.BER_Delta_RightMinusLeft = rightBer - leftBer;
        rows(end + 1, 1) = row; %#ok<AGROW>
    end
end

comparisonTable = struct2table(rows);
comparisonTable = sortrows(comparisonTable, {'ComparisonKey', 'SNR_dB'});
end

function structureTable = build_structure_table(workspaceRoot, auditRoot)
snapshotRoot = fullfile(auditRoot, 'snapshots');
sourceMap = {
    'baseline_8281cb3', fullfile(snapshotRoot, '8281cb3')
    'enhanced_84cd69e', fullfile(snapshotRoot, '84cd69e')
    'current_workspace', workspaceRoot
};

featureSpecs = {
    'stbc_link_simulator', 'sim_mimo_stbc_ofdm.m'
    'frequency_selective_mimo_channel', 'channel_mimo_ofdm.m'
    'pilot_insertion', 'insert_pilots.m'
    'ls_channel_estimation', 'estimate_channel_ls.m'
    'interleaving', 'interleave_bits.m'
    'llr_computation', 'calc_llr_bpsk.m'
    'nrldpc_chain', 'nrldpc_encode_frame.m'
    'lmmse2d_estimation', 'estimate_channel_lmmse2d.m'
};

rows = repmat(struct('Feature', "", 'VersionKey', "", 'Available', false), 0, 1);
for isource = 1:size(sourceMap, 1)
    versionKey = sourceMap{isource, 1};
    sourceDir = sourceMap{isource, 2};
    for ifeature = 1:size(featureSpecs, 1)
        row = struct();
        row.Feature = string(featureSpecs{ifeature, 1});
        row.VersionKey = string(versionKey);
        row.Available = isfile(fullfile(sourceDir, featureSpecs{ifeature, 2}));
        rows(end + 1, 1) = row; %#ok<AGROW>
    end
end

structureTable = struct2table(rows);
structureTable = sortrows(structureTable, {'Feature', 'VersionKey'});
end

function logicTable = build_logic_table(allMetrics, allDiagnostics)
formalMetrics = allMetrics(strcmp(allMetrics.Stage, "formal"), :);

rows = repmat(struct( ...
    'Rule', "", ...
    'Scope', "", ...
    'Status', "", ...
    'ObservedValue', NaN, ...
    'Details', ""), 0, 1);

rows(end + 1, 1) = evaluate_ideal_vs_ls_rule(formalMetrics, 'enhanced_84cd69e', ... %#ok<AGROW>
    'Coded-Soft-Ideal-MMSE', 'Coded-Soft-LS-MMSE');
rows(end + 1, 1) = evaluate_ideal_vs_ls_rule(formalMetrics, 'current_workspace', ... %#ok<AGROW>
    'NRLDPC-Ideal-MMSE', 'NRLDPC-LS-MMSE');
rows(end + 1, 1) = evaluate_exact_zero_nmse_rule(formalMetrics, 'current_workspace', ... %#ok<AGROW>
    'NRLDPC-Ideal-MMSE');
rows(end + 1, 1) = evaluate_nmse_downward_rule(formalMetrics, 'current_workspace', ... %#ok<AGROW>
    'Baseline-Conv-LS-MMSE');
rows(end + 1, 1) = evaluate_nmse_downward_rule(formalMetrics, 'current_workspace', ... %#ok<AGROW>
    'NRLDPC-LS-MMSE');
rows(end + 1, 1) = evaluate_nmse_downward_rule(formalMetrics, 'current_workspace', ... %#ok<AGROW>
    'NRLDPC-LMMSE2D-MMSE');
rows(end + 1, 1) = evaluate_not_random_rule(formalMetrics, 'current_workspace', ... %#ok<AGROW>
    {'Baseline-Conv-LS-MMSE', 'NRLDPC-Ideal-MMSE', 'NRLDPC-LS-MMSE'});
rows(end + 1, 1) = evaluate_conv_path_rule(formalMetrics); %#ok<AGROW>

ldpcRows = allDiagnostics(strcmp(allDiagnostics.VersionKey, "current_workspace") & ...
    strcmp(allDiagnostics.Diagnostic, "ldpc_loopback_bit_errors"), :);
if ~isempty(ldpcRows)
    status = "PASS";
    if ldpcRows.ValueNumeric(1) ~= 0
        status = "FAIL";
    end
    rows(end + 1, 1) = make_logic_row( ... %#ok<AGROW>
        'ldpc_loopback_zero_errors', 'current_workspace', status, ldpcRows.ValueNumeric(1), ...
        char(ldpcRows.ValueText(1)));
end

logicTable = struct2table(rows);
logicTable = sortrows(logicTable, {'Scope', 'Rule'});
end

function stalenessTable = build_staleness_table(workspaceRoot, allMetrics)
currentFormal = allMetrics(strcmp(allMetrics.VersionKey, "current_workspace") & strcmp(allMetrics.Stage, "formal"), :);
oldResultsPath = fullfile(workspaceRoot, 'results', 'results_summary.csv');

resultTimestamp = NaT;
newestCoreTimestamp = NaT;
staleByTimestamp = true;
staleByReproduction = true;
overlapCount = 0;
maxBerDiff = NaN;

if isfile(oldResultsPath)
    resultInfo = dir(oldResultsPath);
    resultTimestamp = datetime(resultInfo.datenum, 'ConvertFrom', 'datenum');

    coreFiles = {
        fullfile(workspaceRoot, 'calc_llr_bpsk.m')
        fullfile(workspaceRoot, 'channel_mimo_ofdm.m')
        fullfile(workspaceRoot, 'sim_mimo_stbc_ofdm.m')
        fullfile(workspaceRoot, 'estimate_channel_lmmse2d.m')
        fullfile(workspaceRoot, 'nrldpc_encode_frame.m')
        fullfile(workspaceRoot, 'nrldpc_decode_frame.m')
    };

    datenumValues = [];
    for i = 1:numel(coreFiles)
        if isfile(coreFiles{i})
            info = dir(coreFiles{i});
            datenumValues(end + 1) = info.datenum; %#ok<AGROW>
        end
    end
    if ~isempty(datenumValues)
        newestCoreTimestamp = datetime(max(datenumValues), 'ConvertFrom', 'datenum');
        staleByTimestamp = resultTimestamp < newestCoreTimestamp;
    end

    oldTable = readtable(oldResultsPath);
    if all(ismember({'Case', 'SNR_dB', 'BER'}, oldTable.Properties.VariableNames))
        joined = innerjoin( ...
            currentFormal(:, {'Case', 'SNR_dB', 'BER'}), ...
            oldTable(:, {'Case', 'SNR_dB', 'BER'}), ...
            'Keys', {'Case', 'SNR_dB'});
        overlapCount = height(joined);
        if overlapCount > 0
            maxBerDiff = max(abs(joined.BER_currentFormal - joined.BER_oldTable));
            staleByReproduction = maxBerDiff > 0.05;
        end
    end
end

rows = repmat(struct( ...
    'CheckName', "", ...
    'Status', "", ...
    'ObservedValue', "", ...
    'Notes', ""), 0, 1);

rows(end + 1, 1) = make_stale_row('result_file_exists', status_string(isfile(oldResultsPath)), ... %#ok<AGROW>
    logical_text(isfile(oldResultsPath)), 'Checks whether the legacy summary file is available.');
rows(end + 1, 1) = make_stale_row('stale_by_timestamp', status_string(staleByTimestamp), ... %#ok<AGROW>
    sprintf('result=%s newest_core=%s', datetime_text(resultTimestamp), datetime_text(newestCoreTimestamp)), ...
    'PASS means the old result file predates newer core code changes and should not be trusted by default.');
rows(end + 1, 1) = make_stale_row('stale_by_reproduction', status_string(staleByReproduction), ... %#ok<AGROW>
    sprintf('overlap=%d max_abs_ber_diff=%.4f', overlapCount, maxBerDiff), ...
    'PASS means fresh reruns differ materially from the old summary.');

stalenessTable = struct2table(rows);
end

function write_report(auditRoot, keyPointTable, comparisonTable, structureTable, logicTable, stalenessTable)
reportPath = fullfile(auditRoot, 'audit_report.md');
fid = fopen(reportPath, 'w');
if fid < 0
    error('Unable to write report: %s', reportPath);
end

cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '# Version Audit Report\n\n');
fprintf(fid, 'Generated: `%s`\n\n', datestr(now, 31));
fprintf(fid, '## Summary\n\n');
fprintf(fid, '- Design completeness: %s\n', summarize_structure_growth(structureTable));
fprintf(fid, '- Logic checks passed: %d / %d\n', sum(strcmp(logicTable.Status, "PASS")), height(logicTable));
fprintf(fid, '- Old summary status: %s\n\n', summarize_staleness(stalenessTable));

fprintf(fid, '## Staleness Check\n\n');
for i = 1:height(stalenessTable)
    fprintf(fid, '- `%s`: `%s` (%s)\n', ...
        stalenessTable.CheckName{i}, stalenessTable.Status{i}, stalenessTable.ObservedValue{i});
    fprintf(fid, '  %s\n', stalenessTable.Notes{i});
end
fprintf(fid, '\n');

fprintf(fid, '## Logic Checks\n\n');
for i = 1:height(logicTable)
    fprintf(fid, '- `%s` / `%s`: `%s`', ...
        logicTable.Scope{i}, logicTable.Rule{i}, logicTable.Status{i});
    if ~isnan(logicTable.ObservedValue(i))
        fprintf(fid, ' (observed=%.4f)', logicTable.ObservedValue(i));
    end
    fprintf(fid, '\n');
    fprintf(fid, '  %s\n', logicTable.Details{i});
end
fprintf(fid, '\n');

fprintf(fid, '## Key BER Points\n\n');
for i = 1:height(keyPointTable)
    fprintf(fid, '- `%s` / `%s`: BER@4dB=%.4g, BER@10dB=%.4g', ...
        keyPointTable.VersionKey{i}, keyPointTable.Case{i}, ...
        keyPointTable.BER_4dB(i), keyPointTable.BER_10dB(i));
    if ~isnan(keyPointTable.NMSE_4dB(i))
        fprintf(fid, ', NMSE@4dB=%.4g', keyPointTable.NMSE_4dB(i));
    end
    fprintf(fid, '\n');
end
fprintf(fid, '\n');

fprintf(fid, '## Pairwise Comparison Highlights\n\n');
comparisonKeys = unique(comparisonTable.ComparisonKey);
for i = 1:numel(comparisonKeys)
    block = comparisonTable(strcmp(comparisonTable.ComparisonKey, comparisonKeys(i)), :);
    fprintf(fid, '- `%s`\n', comparisonKeys{i});
    for j = 1:height(block)
        fprintf(fid, '  SNR=%d dB: `%s/%s` BER=%.4g, `%s/%s` BER=%.4g, delta(right-left)=%.4g\n', ...
            block.SNR_dB(j), ...
            block.LeftVersion{j}, block.LeftCase{j}, block.LeftBER(j), ...
            block.RightVersion{j}, block.RightCase{j}, block.RightBER(j), ...
            block.BER_Delta_RightMinusLeft(j));
    end
end
end

function textValue = summarize_structure_growth(structureTable)
baselineCount = sum(structureTable.Available(strcmp(structureTable.VersionKey, "baseline_8281cb3")));
enhancedCount = sum(structureTable.Available(strcmp(structureTable.VersionKey, "enhanced_84cd69e")));
currentCount = sum(structureTable.Available(strcmp(structureTable.VersionKey, "current_workspace")));
textValue = sprintf('baseline=%d features, enhanced=%d, current=%d.', baselineCount, enhancedCount, currentCount);
end

function textValue = summarize_staleness(stalenessTable)
timestampStatus = stalenessTable.Status(strcmp(stalenessTable.CheckName, "stale_by_timestamp"));
reproStatus = stalenessTable.Status(strcmp(stalenessTable.CheckName, "stale_by_reproduction"));
textValue = sprintf('timestamp=%s, reproduction=%s.', timestampStatus{1}, reproStatus{1});
end

function row = evaluate_ideal_vs_ls_rule(formalMetrics, versionKey, idealCase, lsCase)
idealRows = subset_case(formalMetrics, versionKey, idealCase);
lsRows = subset_case(formalMetrics, versionKey, lsCase);

commonSnr = intersect(idealRows.SNR_dB, lsRows.SNR_dB);
delta = zeros(numel(commonSnr), 1);
for i = 1:numel(commonSnr)
    delta(i) = metric_at_snr(idealRows, 'BER', commonSnr(i)) - metric_at_snr(lsRows, 'BER', commonSnr(i));
end

badPoints = sum(delta > 0.02);
status = "PASS";
if badPoints > max(1, floor(numel(delta) / 4))
    status = "FAIL";
end

row = make_logic_row('ideal_not_worse_than_ls', versionKey, status, mean(delta), ...
    sprintf('Ideal-vs-LS BER delta uses %d common SNR points; positive values mean ideal is worse.', numel(delta)));
end

function row = evaluate_exact_zero_nmse_rule(formalMetrics, versionKey, caseName)
caseRows = subset_case(formalMetrics, versionKey, caseName);
nmseValues = caseRows.NMSE(~isnan(caseRows.NMSE));
status = "PASS";
observed = 0;
if isempty(nmseValues)
    observed = NaN;
else
    observed = max(abs(nmseValues));
    if observed > 1e-12
        status = "FAIL";
    end
end

row = make_logic_row('ideal_nmse_zero', versionKey, status, observed, ...
    'Ideal-CSI rows should report zero channel-estimation error.');
end

function row = evaluate_nmse_downward_rule(formalMetrics, versionKey, caseName)
caseRows = subset_case(formalMetrics, versionKey, caseName);
nmseValues = caseRows.NMSE(~isnan(caseRows.NMSE));
snrValues = caseRows.SNR_dB(~isnan(caseRows.NMSE));

status = "PASS";
observed = NaN;
details = 'No NMSE values available.';
if numel(nmseValues) >= 2
    slope = polyfit(double(snrValues), double(nmseValues), 1);
    observed = slope(1);
    details = sprintf('Negative linear-fit slope means NMSE trends downward with SNR for `%s`.', caseName);
    if slope(1) >= 0 || nmseValues(end) >= nmseValues(1)
        status = "FAIL";
    end
end

row = make_logic_row('estimated_nmse_downward', string(versionKey) + "/" + string(caseName), status, observed, details);
end

function row = evaluate_not_random_rule(formalMetrics, versionKey, caseNames)
status = "PASS";
worstBer = -Inf;
failedCases = strings(0, 1);
for i = 1:numel(caseNames)
    caseRows = subset_case(formalMetrics, versionKey, caseNames{i});
    midHigh = caseRows(caseRows.SNR_dB >= 4, :);
    if isempty(midHigh)
        continue;
    end
    worstBer = max(worstBer, max(midHigh.BER));
    if any(midHigh.BER >= 0.25)
        failedCases(end + 1, 1) = string(caseNames{i}); %#ok<AGROW>
    end
end

if ~isempty(failedCases)
    status = "FAIL";
end

row = make_logic_row('mid_high_snr_not_random', versionKey, status, worstBer, ...
    sprintf('Failed cases: %s', strjoin(cellstr(failedCases'), ', ')));
if isempty(failedCases)
    row.Details = 'All checked cases stay comfortably below BER=0.25 for SNR >= 4 dB.';
end
end

function row = evaluate_conv_path_rule(formalMetrics)
baselineRows = subset_case(formalMetrics, 'baseline_8281cb3', 'Coded-Soft');
enhancedRows = subset_case(formalMetrics, 'enhanced_84cd69e', 'Coded-Soft-Ideal-MMSE');
currentRows = subset_case(formalMetrics, 'current_workspace', 'Conv-Ideal-MMSE-Audit');

commonSnr = intersect(intersect(baselineRows.SNR_dB, enhancedRows.SNR_dB), currentRows.SNR_dB);
bestDelta = Inf;
for i = 1:numel(commonSnr)
    baselineBer = metric_at_snr(baselineRows, 'BER', commonSnr(i));
    enhancedBer = metric_at_snr(enhancedRows, 'BER', commonSnr(i));
    currentBer = metric_at_snr(currentRows, 'BER', commonSnr(i));
    bestDelta = min(bestDelta, min(enhancedBer, currentBer) - baselineBer);
end

status = "PASS";
if bestDelta > 0
    status = "FAIL";
end

row = make_logic_row('upgraded_conv_path_not_fully_worse_than_8281', 'cross_version', status, bestDelta, ...
    'Negative observed values mean at least one upgraded convolutional path beats the 8281 soft baseline on a common SNR point.');
end

function row = make_logic_row(ruleName, scope, status, observedValue, details)
row = struct();
row.Rule = string(ruleName);
row.Scope = string(scope);
row.Status = string(status);
row.ObservedValue = observedValue;
row.Details = string(details);
end

function row = make_stale_row(checkName, status, observedValue, notes)
row = struct();
row.CheckName = string(checkName);
row.Status = string(status);
row.ObservedValue = string(observedValue);
row.Notes = string(notes);
end

function caseRows = subset_case(metricsTable, versionKey, caseName)
caseRows = metricsTable(strcmp(metricsTable.VersionKey, string(versionKey)) & ...
    strcmp(metricsTable.Case, string(caseName)), :);
caseRows = sortrows(caseRows, 'SNR_dB');
end

function value = metric_at_snr(caseRows, columnName, snrValue)
match = caseRows(caseRows.SNR_dB == snrValue, :);
if isempty(match)
    value = NaN;
else
    value = match.(columnName)(1);
end
end

function textValue = logical_text(flag)
if flag
    textValue = 'true';
else
    textValue = 'false';
end
end

function textValue = datetime_text(dt)
if isnat(dt)
    textValue = 'N/A';
else
    textValue = char(string(dt, 'yyyy-MM-dd HH:mm:ss'));
end
end

function status = status_string(flag)
if flag
    status = "PASS";
else
    status = "FAIL";
end
end
