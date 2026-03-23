function snrReport = auto_select_snr_range(frameworkCfg, routeSpecs)
currentSnrDb = frameworkCfg.snr.initial(:).';
history = struct([]);
reportLines = { ...
    '# SNR 选择报告'; ...
    ''; ...
    sprintf('- 初始范围：`%s` dB', num2str(currentSnrDb)); ...
    sprintf('- 粗扫步长：`%d` dB', frameworkCfg.snr.stepCoarse); ...
    sprintf('- 扩展步长：`%d` dB', frameworkCfg.snr.stepExpand); ...
    ''};

for iter = 1:frameworkCfg.snr.maxExpansions
    coarseResults = run_route_case(routeSpecs(1), currentSnrDb, frameworkCfg, 'coarse');
    if numel(routeSpecs) > 1
        coarseResults(numel(routeSpecs), 1) = coarseResults;
    end
    for i = 2:numel(routeSpecs)
        coarseResults(i) = run_route_case(routeSpecs(i), currentSnrDb, frameworkCfg, 'coarse');
    end

    coverage = check_snr_coverage(coarseResults, frameworkCfg);
    history(iter).snrDb = currentSnrDb; %#ok<AGROW>
    history(iter).coverage = coverage;
    history(iter).results = coarseResults;

    reportLines{end + 1} = sprintf('## 第 %d 轮', iter); %#ok<AGROW>
    reportLines{end + 1} = sprintf('- 当前范围：`%s` dB', num2str(currentSnrDb)); %#ok<AGROW>
    reportLines{end + 1} = sprintf('- 覆盖性判断：%s', coverage.reason); %#ok<AGROW>

    if coverage.isSufficient && ~coverage.needLeft && ~coverage.needRight
        reportLines{end + 1} = '- 停止原因：关键瀑布区已经覆盖充分。'; %#ok<AGROW>
        reportLines{end + 1} = ''; %#ok<AGROW>
        break;
    end

    if coverage.needLeft
        newLeft = max(frameworkCfg.snr.minDb, min(currentSnrDb) - frameworkCfg.snr.stepExpand);
        addLeft = newLeft:frameworkCfg.snr.stepCoarse:(min(currentSnrDb) - frameworkCfg.snr.stepCoarse);
        currentSnrDb = unique([addLeft, currentSnrDb], 'sorted');
        reportLines{end + 1} = sprintf('- 向左扩展后范围：`%s` dB', num2str(currentSnrDb)); %#ok<AGROW>
    end

    if coverage.needRight
        newRight = min(frameworkCfg.snr.maxDb, max(currentSnrDb) + frameworkCfg.snr.stepExpand);
        addRight = (max(currentSnrDb) + frameworkCfg.snr.stepCoarse):frameworkCfg.snr.stepCoarse:newRight;
        currentSnrDb = unique([currentSnrDb, addRight], 'sorted');
        reportLines{end + 1} = sprintf('- 向右扩展后范围：`%s` dB', num2str(currentSnrDb)); %#ok<AGROW>
    end

    reportLines{end + 1} = ''; %#ok<AGROW>
end

if isempty(history)
    error('auto_select_snr_range:NoHistory', 'SNR selection did not produce any coarse run.');
end

lastHistory = history(numel(history));
snrReport = struct();
snrReport.initialSnrDb = frameworkCfg.snr.initial;
snrReport.finalSnrDb = currentSnrDb;
snrReport.coverage = lastHistory.coverage;
snrReport.coarseResults = lastHistory.results;
snrReport.history = history;
snrReport.lines = reportLines;
end
