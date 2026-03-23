function cleanupReport = cleanup_project(applyChanges)
if nargin < 1
    applyChanges = false;
end

frameworkCfg = default_experiment_framework_config();
ensure_dir(frameworkCfg.paths.archiveDir);
ensure_dir(frameworkCfg.paths.auditDir);

allMFiles = dir(fullfile(frameworkCfg.rootDir, "**", "*.m"));
dependencyTable = build_dependency_table(allMFiles);
archiveItems = collect_archive_candidates(frameworkCfg);

moveLog = table(strings(0, 1), strings(0, 1), strings(0, 1), ...
    'VariableNames', {'Source', 'Destination', 'Reason'});

if applyChanges
    for i = 1:numel(archiveItems)
        srcPath = archiveItems(i).path;
        if ~exist(srcPath, "file") && ~exist(srcPath, "dir")
            continue;
        end
        relPath = erase(srcPath, frameworkCfg.rootDir + filesep);
        dstPath = fullfile(frameworkCfg.paths.archiveDir, relPath);
        ensure_dir(fileparts(dstPath));
        movefile(srcPath, dstPath);
        moveLog = [moveLog; {string(srcPath), string(dstPath), string(archiveItems(i).reason)}]; %#ok<AGROW>
    end
end

cleanupReport = struct();
cleanupReport.dependencyTable = dependencyTable;
cleanupReport.moveLog = moveLog;
cleanupReport.archiveItems = archiveItems;

writetable(dependencyTable, fullfile(frameworkCfg.paths.tableDir, "cleanup_dependency_report.csv"));
if ~isempty(moveLog)
    writetable(moveLog, fullfile(frameworkCfg.paths.tableDir, "cleanup_move_log.csv"));
end
write_text_file(fullfile(frameworkCfg.paths.auditDir, "cleanup_report.md"), ...
    build_cleanup_report_lines(dependencyTable, moveLog, archiveItems, applyChanges));
save(fullfile(frameworkCfg.paths.rawDir, "cleanup_report.mat"), "cleanupReport");
end

function dependencyTable = build_dependency_table(allMFiles)
names = strings(numel(allMFiles), 1);
paths = strings(numel(allMFiles), 1);
incoming = zeros(numel(allMFiles), 1);
outgoing = zeros(numel(allMFiles), 1);

for i = 1:numel(allMFiles)
    names(i) = string(erase(allMFiles(i).name, ".m"));
    paths(i) = string(fullfile(allMFiles(i).folder, allMFiles(i).name));
end

for i = 1:numel(allMFiles)
    content = fileread(fullfile(allMFiles(i).folder, allMFiles(i).name));
    for j = 1:numel(names)
        if i == j
            continue;
        end
        pattern = "(?<![\w])" + names(j) + "\s*\(";
        if ~isempty(regexp(content, pattern, "once")) %#ok<RGXP1>
            outgoing(i) = outgoing(i) + 1;
            incoming(j) = incoming(j) + 1;
        end
    end
end

dependencyTable = table(names, paths, incoming, outgoing, ...
    'VariableNames', {'Function', 'Path', 'IncomingRefs', 'OutgoingRefs'});
dependencyTable = sortrows(dependencyTable, "IncomingRefs", "descend");
end

function archiveItems = collect_archive_candidates(frameworkCfg)
archiveItems = struct("path", {}, "reason", {});
rootDir = frameworkCfg.rootDir;

for i = 1:numel(frameworkCfg.cleanup.obviousPatterns)
    items = dir(fullfile(rootDir, "**", frameworkCfg.cleanup.obviousPatterns{i}));
    for j = 1:numel(items)
        fullPath = fullfile(items(j).folder, items(j).name);
        if contains(fullPath, [filesep "archive_unused" filesep]) || contains(fullPath, [filesep ".git" filesep])
            continue;
        end
        archiveItems(end + 1) = struct("path", fullPath, "reason", "历史脚本或重复输出"); %#ok<AGROW>
    end
end

for i = 1:numel(frameworkCfg.cleanup.obviousDirectories)
    fullPath = frameworkCfg.cleanup.obviousDirectories{i};
    if exist(fullPath, "dir")
        archiveItems(end + 1) = struct("path", fullPath, "reason", "旧工程副本或历史结果目录"); %#ok<AGROW>
    end
end

resultsDir = frameworkCfg.paths.resultDir;
if exist(resultsDir, "dir")
    resultDirs = dir(resultsDir);
    for i = 1:numel(resultDirs)
        if ~resultDirs(i).isdir || startsWith(resultDirs(i).name, ".")
            continue;
        end
        for j = 1:numel(frameworkCfg.cleanup.resultPrefixes)
            if startsWith(resultDirs(i).name, frameworkCfg.cleanup.resultPrefixes{j})
                archiveItems(end + 1) = struct( ...
                    "path", fullfile(resultsDir, resultDirs(i).name), ...
                    "reason", "与新的一键实验框架无关的历史实验输出"); %#ok<AGROW>
                break;
            end
        end
    end

    rootResultFiles = dir(fullfile(resultsDir, "*.*"));
    for i = 1:numel(rootResultFiles)
        if rootResultFiles(i).isdir
            continue;
        end
        if startsWith(rootResultFiles(i).name, "route_compare_") || startsWith(rootResultFiles(i).name, "branch_")
            continue;
        end
        archiveItems(end + 1) = struct( ...
            "path", fullfile(rootResultFiles(i).folder, rootResultFiles(i).name), ...
            "reason", "根目录历史结果文件"); %#ok<AGROW>
    end
end

archiveItems = unique_archive_items(archiveItems);
end

function archiveItems = unique_archive_items(archiveItems)
if isempty(archiveItems)
    return;
end
paths = string({archiveItems.path});
[~, idx] = unique(paths, "stable");
archiveItems = archiveItems(idx);
end

function lines = build_cleanup_report_lines(dependencyTable, moveLog, archiveItems, applyChanges)
lines = {
    "# 项目清理报告"
    ""
    "## 保留的关键文件"
    "- `run_all_experiments.m`：一键运行入口。"
    "- `experiments/`：主线对比、增量证明、内部拆解、动态 SNR 与审查模块。"
    "- `src/`：仿真控制、绘图与指标模块。"
    "- 根目录 PHY 辅助函数：继续保留，供 A/B/C/D/E 复用。"
    ""
    "## 依赖关系摘要"};

topN = min(12, height(dependencyTable));
for i = 1:topN
    lines{end + 1} = sprintf("- %s：被引用 %d 次，向外引用 %d 次。", ... %#ok<AGROW>
        dependencyTable.Function(i), dependencyTable.IncomingRefs(i), dependencyTable.OutgoingRefs(i));
end

lines{end + 1} = "";
lines{end + 1} = "## 计划归档项";
for i = 1:numel(archiveItems)
    lines{end + 1} = sprintf("- `%s`：%s。", archiveItems(i).path, archiveItems(i).reason); %#ok<AGROW>
end

lines{end + 1} = "";
if applyChanges
    lines{end + 1} = "## 实际移动结果";
    if isempty(moveLog)
        lines{end + 1} = "- 当前无需移动文件。";
    else
        for i = 1:height(moveLog)
            lines{end + 1} = sprintf("- `%s` -> `%s`：%s。", ... %#ok<AGROW>
                moveLog.Source(i), moveLog.Destination(i), moveLog.Reason(i));
        end
    end
else
    lines{end + 1} = "## 当前状态";
    lines{end + 1} = "- 当前仅完成扫描，尚未移动文件。";
end
end
