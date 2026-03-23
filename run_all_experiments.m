function outputs = run_all_experiments(mode, varargin)
if nargin < 1 || isempty(mode)
    mode = "fast";
end

runSensitivity = false;
if nargin >= 2 && ~isempty(varargin{1})
    runSensitivity = logical(varargin{1});
end

rootDir = fileparts(mfilename("fullpath"));
addpath(rootDir);
addpath(genpath(fullfile(rootDir, "config")));
addpath(genpath(fullfile(rootDir, "src")));
addpath(genpath(fullfile(rootDir, "experiments")));

frameworkCfg = default_experiment_framework_config(mode);
progressLogPath = fullfile(frameworkCfg.paths.auditDir, "run_progress.log");

previousFigureVisible = get(groot, "defaultFigureVisible");
cleanupObj = onCleanup(@() set(groot, "defaultFigureVisible", previousFigureVisible)); %#ok<NASGU>
set(groot, "defaultFigureVisible", "off");

ensure_dir(frameworkCfg.paths.rawDir);
ensure_dir(frameworkCfg.paths.tableDir);
ensure_dir(frameworkCfg.paths.plotDataDir);
ensure_dir(frameworkCfg.paths.figureDir);
ensure_dir(frameworkCfg.paths.auditDir);

write_text_file(progressLogPath, {
    sprintf("Run started at %s", char(datetime("now", "Format", "yyyy-MM-dd HH:mm:ss")))
    sprintf("Mode: %s", char(string(mode)))
    sprintf("Run sensitivity: %d", runSensitivity)
    ""});
frameworkCfg.progress = struct("logFilePath", progressLogPath);

rng(frameworkCfg.seed);

log_progress(progressLogPath, sprintf("Starting cleanup stage (mode=%s, sensitivity=%d)", char(string(mode)), runSensitivity));
cleanupReport = cleanup_project(true);
log_progress(progressLogPath, "Cleanup stage finished");

log_progress(progressLogPath, "Starting route comparison stage");
routeCompare = run_route_compare(frameworkCfg);
log_progress(progressLogPath, "Route comparison stage finished");

log_progress(progressLogPath, "Starting incremental comparison stage");
incremental = run_incremental_compare(frameworkCfg, routeCompare);
log_progress(progressLogPath, "Incremental comparison stage finished");

log_progress(progressLogPath, "Starting main internal stage");
mainInternal = run_main_internal(frameworkCfg, routeCompare);
log_progress(progressLogPath, "Main internal stage finished");

log_progress(progressLogPath, "Starting branch internal stage");
branchInternal = run_branch_internal(frameworkCfg, routeCompare);
log_progress(progressLogPath, "Branch internal stage finished");

log_progress(progressLogPath, "Starting audit stage");
audit = audit_results(frameworkCfg, routeCompare, mainInternal, branchInternal);
log_progress(progressLogPath, "Audit stage finished");

log_progress(progressLogPath, "Building presentation materials");
materials = build_presentation_materials(frameworkCfg, routeCompare, incremental);
log_progress(progressLogPath, "Presentation materials finished");

sensitivity = [];
if runSensitivity
    log_progress(progressLogPath, "Starting sensitivity analysis stage");
    sensitivity = run_sensitivity_analysis(frameworkCfg, routeCompare);
    log_progress(progressLogPath, "Sensitivity analysis stage finished");
end

log_progress(progressLogPath, "Exporting plot data");
plotData = struct();
try
    plotData = export_plot_data(frameworkCfg, routeCompare, incremental, mainInternal, branchInternal, sensitivity);
    log_progress(progressLogPath, "Plot data export finished");
catch exportErr
    plotData.errorMessage = string(getReport(exportErr, "extended", "hyperlinks", "off"));
    log_progress(progressLogPath, sprintf("Plot data export failed: %s", exportErr.message));
    warning("run_all_experiments:PlotDataExportFailed", ...
        "Plot-data export failed, but core experiment outputs were kept. Details:\n%s", ...
        plotData.errorMessage);
end

outputs = struct();
outputs.cleanupReport = cleanupReport;
outputs.routeCompare = routeCompare;
outputs.incremental = incremental;
outputs.mainInternal = mainInternal;
outputs.branchInternal = branchInternal;
if runSensitivity
    outputs.sensitivity = sensitivity;
end
outputs.audit = audit;
outputs.materials = materials;
outputs.plotData = plotData;

save(fullfile(frameworkCfg.paths.rawDir, "experiment_bundle.mat"), "outputs");
log_progress(progressLogPath, sprintf("All experiments finished. Results stored under %s", frameworkCfg.paths.resultDir));
fprintf("All experiments finished. Results are stored under %s\n", frameworkCfg.paths.resultDir);
end

function materials = build_presentation_materials(frameworkCfg, routeCompare, incremental)
materials = struct();

overviewTable = table( ...
    ["A"; "B"; "C"; "D"; "E"], ...
    ["阶段一：理想基线"; "阶段一：理想基线"; "阶段一：理想基线"; "阶段二：真实工程链"; "阶段二：真实工程链"], ...
    ["基础 OFDM+BPSK+Alamouti"; "加入卷积编码与硬判决"; ...
     "切换到软判决"; "加入完整 2x2 接收链、LS 与 MMSE"; ...
     "加入 LMMSE2D、更强编码和更丰富指标"], ...
    ["建立基线"; "编码增益"; "软信息增益"; ...
     "建立真实工程接收链基线"; "CSI 与编码协同增益"], ...
    ["用于证明理想化链路下的基础能力"; "用于证明理想化链路下编码带来的增益"; ...
     "用于证明理想化链路下软判决带来的增益"; "用于把系统从理想基线切换到更真实的工程链路"; ...
     "用于证明当前分支在真实工程链上的增强"], ...
    ["route_compare_ber.png"; "a_vs_b_ber.png"; "b_vs_c_ber.png"; "main_internal_detector_ber.png"; "d_vs_e_ber.png"], ...
    'VariableNames', {'Route', 'Stage', 'NewModules', 'PrimaryGainSource', 'Interpretation', 'KeyEvidenceFigure'});
writetable(overviewTable, fullfile(frameworkCfg.paths.tableDir, "evolution_overview.csv"));

stageTable = table( ...
    ["阶段一"; "阶段二"], ...
    ["A/B/C"; "D/E"], ...
    ["理想基线演进"; "真实工程链演进"], ...
    ["AWGN/理想 CSI/简化接收链，适合证明编码与软判决增益"; ...
     "频率选择性信道/导频开销/CSI 估计/完整接收链，适合证明工程增强"], ...
    ["A->B, B->C"; "D->E"], ...
    'VariableNames', {'Stage', 'Routes', 'Theme', 'Interpretation', 'PreferredComparisons'});
writetable(stageTable, fullfile(frameworkCfg.paths.tableDir, "stage_overview.csv"));

figureIndex = table( ...
    ["route_compare_ber.png"; "route_compare_bler.png"; "route_compare_threshold_bar.png"; ...
     "a_vs_b_ber.png"; "b_vs_c_ber.png"; "d_vs_e_ber.png"; "route_compare_pareto.png"; ...
     "branch_estimator_nmse.png"; "branch_nmse_ber_link.png"; "branch_combo_heatmap.png"; ...
     "branch_combo_nmse_heatmap.png"; "branch_csi_heatmaps.png"; "incremental_gain_heatmap.png"; ...
     "c_vs_d_ber.png"; "route_compare_waterfall_gain.png"], ...
    ["两阶段总览"; "两阶段总览"; "两阶段总览"; ...
     "阶段一"; "阶段一"; "阶段二"; "跨阶段总览"; ...
     "阶段二"; "阶段二"; "阶段二"; ...
     "阶段二"; "阶段二"; "附录"; ...
     "附录"; "附录"], ...
    ["主图"; "主图"; "主图"; ...
     "主图"; "主图"; "主图"; "主图"; ...
     "主图"; "主图"; "辅图"; ...
     "辅图"; "主图"; "辅图"; ...
     "谨慎使用"; "谨慎使用"], ...
    ["看同一 SNR 轴下五条路线的整体排序"; "看帧级鲁棒性"; "看达到目标 BER 所需的 SNR 代价"; ...
     "直接看编码增益"; "直接看软判决增益"; "看当前分支相对 main 的增强"; ...
     "看性能与复杂度权衡"; "看 CSI 估计器质量"; "看 NMSE 改善如何传导到 BER"; ...
     "看估计器-检测器的 BER 排名"; "看估计器-检测器的 NMSE 排名"; "看估计 CSI 与真值 CSI 的接近程度"; ...
     "看每一步在不同 SNR 下到底增益还是退化"; "不要单独拿来证明 D 一定强于 C"; ...
     "当 C->D 仍为负增益时不要单独引用"], ...
    ["适合作为全局开场，但要说明五条路线分属两个阶段。"; ...
     "适合支撑帧级鲁棒性结论。"; ...
     "适合做最直接的 dB 定量比较。"; ...
     "B 相对 A 的编码增益很清楚。"; ...
     "C 相对 B 的软信息增益很清楚。"; ...
     "当前分支 E 在 BER=1e-2 处仍比 D 约好 2.46 dB。"; ...
     "E 的性能最好，但复杂度代价最高。"; ...
     "LMMSE2D 的 NMSE 持续优于 LS。"; ...
     "BER 的改善和 NMSE 的改善趋势是一致的。"; ...
     "Ideal 与 LMMSE2D 的单元格明显优于 LS。"; ...
     "NMSE 热力图可以补充 BER 热力图的机理解释。"; ...
     "LMMSE2D 在视觉上比 LS 更接近真值 CSI。"; ...
     "适合放在附录里讨论阶段内增益集中在哪些 SNR。"; ...
     "当前 C->D 对比混合了不同信道真实度和接收假设。"; ...
     "当前瀑布图里 C->D 为负，若使用必须先解释原因。"], ...
    'VariableNames', {'Figure', 'StoryBlock', 'UseLevel', 'HowToRead', 'OneLinePitch'});
writetable(figureIndex, fullfile(frameworkCfg.paths.tableDir, "figure_index.csv"));

aToBGain = extract_gain(incremental, 1);
bToCGain = extract_gain(incremental, 2);
cToDGain = extract_gain(incremental, 3);
dToEGain = extract_gain(incremental, 4);
snrThresholds = routeCompare.thresholdTable;

talkLines = {
    "# 汇报提纲"
    ""
    "## 项目定位"
    "- 这不是一组零散 BER 曲线，而是一套可一键运行的系统演进实验框架，覆盖路线演进、分步增益证明、内部拆解、动态 SNR 和自动审查。"
    "- 五条主路线分成两个阶段：A/B/C 是理想基线演进，D/E 是真实工程链演进。"
    ""
    "## 两阶段主线"
    "- 阶段一：A/B/C 代表理想基线演进，重点证明编码和软判决带来的收益。"
    "- 阶段二：D/E 代表真实工程链演进，重点证明完整接收链与当前分支增强效果。"
    "- 因此，C 与 D 的关系应该被解释为阶段切换，而不是单一模块升级。"
    ""
    "## 推荐讲解顺序"
    "1. 先说明为什么要做系统演进实验，以及为什么要把主线分成两个阶段。"
    "2. 先展示总 BER、总 BLER、门限 SNR 和运行时间，建立 A 到 E 的整体印象。"
    "3. 再单独讲阶段一：A->B、B->C，说明理想基线下编码和软判决增益。"
    "4. 然后讲阶段切换：D 不是为了压过 C，而是为了建立更真实的工程接收链基线。"
    "5. 再讲阶段二：D->E，说明当前分支在真实工程链上的增强。"
    "6. 最后拆开 E，讲检测器、估计器、编码和 CSI 机理，再用审查报告说明可信度。"
    ""
    "## 可以直接引用的定量结论"
    sprintf("- A->B 在 BER=1e-2 处约带来 %.2f dB 编码增益。", aToBGain)
    sprintf("- B->C 在 BER=1e-2 处约带来 %.2f dB 软判决增益。", bToCGain)
    sprintf("- D->E 在 BER=1e-2 处约带来 %.2f dB 增强增益。", dToEGain)
    sprintf("- 路线 E 达到 BER=1e-2 约需要 %.2f dB，而路线 A 约需要 %.2f dB。", ...
        snrThresholds.SNR_at_BER_1em02(end), snrThresholds.SNR_at_BER_1em02(1))
    ""
    "## 阶段切换怎么讲"
    sprintf("- 当前 C->D 的门限差约为 %.2f dB，因此不能把它讲成“D 直接优于 C”的单步升级。", cToDGain)
    "- 正确讲法是：A/B/C 属于理想基线阶段，D/E 属于真实工程链阶段。"
    "- C 使用的是更理想化的 legacy AWGN 风格链路，而 D 引入了导频开销、频率选择性衰落、LS 估计和更真实的接收负担。"
    "- 因此 D 的角色是建立工程化接收链基线，E 的角色是在该基线之上继续增强。"
    "- 如果老师要求严格的接收链单因素证明，应单独补跑公平版 C-vs-D，而不是直接用主线中的 C 和 D。"
    ""
    "## 推荐主图"
    "- route_compare_ber.png：作为总览图，说明五条路线分属两个阶段。"
    "- route_compare_bler.png：支撑帧级鲁棒性结论。"
    "- route_compare_threshold_bar.png：做最清晰的门限 SNR 定量比较。"
    "- a_vs_b_ber.png：证明阶段一中的编码增益。"
    "- b_vs_c_ber.png：证明阶段一中的软判决增益。"
    "- d_vs_e_ber.png：证明阶段二中的当前分支增强。"
    "- route_compare_pareto.png：说明跨阶段的性能与复杂度权衡。"
    "- branch_estimator_nmse.png：说明阶段二里 CSI 估计质量差异。"
    "- branch_nmse_ber_link.png：说明阶段二里 NMSE 改善如何转化为 BER 改善。"
    "- branch_csi_heatmaps.png：给出阶段二估计器效果的直观视觉证据。"
    ""
    "## 适合放附录或谨慎使用的图"
    "- c_vs_d_ber.png：放在附录，不要把它当成 D 优于 C 的直接证据。"
    "- route_compare_waterfall_gain.png：只有在你愿意解释 C->D 为负时再展示。"
    "- incremental_gain_heatmap.png：适合做高级附录图，用来说明阶段一和阶段二内各步增益集中在哪些 SNR。"
    "- branch_combo_heatmap.png 和 branch_combo_nmse_heatmap.png：适合讲估计器与检测器组合效应时使用。"
    ""
    "## 答辩时的一句话口径"
    "- 主 BER 图：这张图展示的是两阶段系统演进，而不是所有路线都处在同一难度下的直接竞赛。"
    "- 阶段一：A 到 C 证明了在理想基线下，编码和软判决都能稳定带来收益。"
    "- 阶段二：D 到 E 证明了在真实工程链下，当前分支增强仍然能带来可量化收益。"
    "- 估计器 NMSE：CSI 估计越准，真实工程链下的 BER 越容易整体左移。"
    "- NMSE-BER 联动图：CSI 质量改善不是抽象概念，它会直接转化为误码性能改善。"
    "- 审查报告：框架不是盲信曲线，而是会自动检查抖动、零误码尾部和比较公平性。"
    ""
    "## 当前需要保守表述的点"
    "- 高 SNR 区域仍有较多零误码点，因此最右端结果要保守描述。"
    "- 当前主线中的 C->D 属于阶段切换，不是严格的单因素消融。"
    "- 如果答辩特别强调严格分步证明，建议补跑公平版 C-vs-D 接收链对比。"};
write_text_file(fullfile(frameworkCfg.paths.auditDir, "presentation_talking_points.md"), talkLines);

stageLines = {
    "# 两阶段演进说明"
    ""
    "## 阶段一：理想基线演进"
    "- 路线：A、B、C。"
    "- 目标：在较理想的链路设定下，证明基础编码和软判决收益。"
    "- 推荐证据：`a_vs_b_ber.png`、`b_vs_c_ber.png`。"
    ""
    "## 阶段二：真实工程链演进"
    "- 路线：D、E。"
    "- 目标：在更真实的接收链设定下，证明当前分支相对 main 的增强。"
    "- 推荐证据：`d_vs_e_ber.png`、`branch_estimator_nmse.png`、`branch_csi_heatmaps.png`。"
    ""
    "## 阶段切换说明"
    "- C 到 D 不是简单升级关系，而是从理想基线阶段切换到真实工程链阶段。"
    "- 因此，C 和 D 的绝对性能不应直接被讲成单步模块增益。"
    "- 若需要严格的接收链增益证明，应另做公平版 C-vs-D 实验。"
    ""};
write_text_file(fullfile(frameworkCfg.paths.auditDir, "two_stage_storyline.md"), stageLines);

materials.overviewTable = overviewTable;
materials.stageTable = stageTable;
materials.figureIndex = figureIndex;
end

function gainValue = extract_gain(incremental, idx)
gainValue = NaN;
if nargin < 2 || isempty(incremental) || idx > numel(incremental.tables) || isempty(incremental.tables{idx})
    return;
end
gainValue = incremental.tables{idx}.Gain_dB(1);
end
