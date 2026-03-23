function varargout = experiment_suite_core(action, varargin)
switch lower(string(action))
    case "run_all"
        mode = suite_get_arg(varargin, 1, 'fast');
        resultRoot = suite_get_arg(varargin, 2, '');
        ctx = suite_create_context(mode, resultRoot, true);
        suite_save_context(ctx);

        groupNames = suite_all_group_names();
        outputs = struct();
        for i = 1:numel(groupNames)
            groupData = suite_run_and_save_group(ctx, groupNames{i});
            outputs.(groupNames{i}) = groupData;
        end

        suite_write_summary_report(ctx, outputs);
        save(fullfile(ctx.matDir, 'suite_bundle.mat'), 'outputs', 'ctx');
        varargout = {outputs, ctx.resultRoot};

    case "run_group"
        groupName = char(suite_get_arg(varargin, 1, 'evolution'));
        mode = suite_get_arg(varargin, 2, 'fast');
        resultRoot = suite_get_arg(varargin, 3, '');
        ctx = suite_create_context(mode, resultRoot, false);
        suite_save_context(ctx);

        groupData = suite_run_and_save_group(ctx, groupName);
        varargout = {groupData, ctx.resultRoot};

    case "plot_all"
        resultRoot = char(suite_get_arg(varargin, 1, ''));
        ctx = suite_load_or_create_plot_context(resultRoot, true);
        groupNames = suite_all_group_names();
        for i = 1:numel(groupNames)
            suite_plot_saved_group(ctx, groupNames{i});
        end
        varargout = {ctx.resultRoot};

    case "plot_group"
        groupName = char(suite_get_arg(varargin, 1, 'evolution'));
        resultRoot = char(suite_get_arg(varargin, 2, ''));
        ctx = suite_load_or_create_plot_context(resultRoot, false);
        groupData = suite_plot_saved_group(ctx, groupName);
        varargout = {groupData, ctx.resultRoot};

    otherwise
        error('Unsupported action: %s', action);
end
end

function value = suite_get_arg(args, idx, defaultValue)
if numel(args) >= idx && ~isempty(args{idx})
    value = args{idx};
else
    value = defaultValue;
end
end

function groupNames = suite_all_group_names()
groupNames = { ...
    'evolution', ...
    'coding', ...
    'detector', ...
    'estimation', ...
    'channel_model', ...
    'ideal_fix', ...
    'robustness', ...
    'repeatability'};
end

function ctx = suite_create_context(mode, resultRoot, resetNotes)
mode = lower(char(mode));
profile = suite_build_profile(mode);
cfgBase = default_sim_config();
cfgBase = suite_apply_profile(cfgBase, profile);

if nargin < 2 || isempty(resultRoot)
    resultRoot = fullfile(pwd, 'results', ['experiment_suite_' mode]);
end

figureDir = fullfile(resultRoot, 'figures');
tableDir = fullfile(resultRoot, 'tables');
matDir = fullfile(resultRoot, 'mat');
if ~exist(resultRoot, 'dir')
    mkdir(resultRoot);
end
if ~exist(figureDir, 'dir')
    mkdir(figureDir);
end
if ~exist(tableDir, 'dir')
    mkdir(tableDir);
end
if ~exist(matDir, 'dir')
    mkdir(matDir);
end

ctx = struct();
ctx.mode = mode;
ctx.profile = profile;
ctx.cfgBase = cfgBase;
ctx.resultRoot = resultRoot;
ctx.figureDir = figureDir;
ctx.tableDir = tableDir;
ctx.matDir = matDir;
ctx.figureNotePath = fullfile(resultRoot, 'figure_notes.md');
ctx.summaryPath = fullfile(resultRoot, 'suite_summary.md');
ctx.fontName = suite_pick_font();
ctx.plotSize = [120 80 1080 680];
ctx.referenceSnr = profile.referenceSnr;
ctx.targetBer = profile.targetBer;
ctx.toolboxes = struct( ...
    'ldpc5g', cfgBase.ldpc.use5GToolbox, ...
    'channel5g', cfgBase.channel.use5GToolbox);

suite_init_figure_notes(ctx, resetNotes);
end

function ctx = suite_load_or_create_plot_context(resultRoot, resetNotes)
contextPath = fullfile(resultRoot, 'mat', 'suite_context.mat');
if exist(contextPath, 'file')
    loaded = load(contextPath, 'ctx');
    ctx = loaded.ctx;
    ctx.fontName = suite_pick_font();
    suite_init_figure_notes(ctx, resetNotes);
else
    ctx = suite_create_context('fast', resultRoot, resetNotes);
end
end

function suite_save_context(ctx)
save(fullfile(ctx.matDir, 'suite_context.mat'), 'ctx');
end

function suite_init_figure_notes(ctx, resetNotes)
if nargin < 2
    resetNotes = false;
end

if resetNotes || ~exist(ctx.figureNotePath, 'file')
    fid = fopen(ctx.figureNotePath, 'w');
    if fid < 0
        error('Unable to write figure note file: %s', ctx.figureNotePath);
    end
    cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>
    fprintf(fid, '# 图表说明\n\n');
    fprintf(fid, '- 结果目录：`%s`\n', ctx.resultRoot);
    fprintf(fid, '- 模式：`%s`\n', ctx.mode);
    fprintf(fid, '- 生成时间：`%s`\n\n', datestr(now, 31));
end
end

function profile = suite_build_profile(mode)
profile = struct();
profile.mode = mode;
profile.targetBer = 1e-2;
profile.referenceSnr = 0;
profile.repeatSnr = -2;
profile.snapshotSnr = 0;
profile.robustnessSnr = -2;
profile.robustness = struct( ...
    'pilotSpacing', [2 4 8], ...
    'delaySpreadNs', [100 300 1000], ...
    'speedKmh', [3 30 120]);

switch lower(mode)
    case 'full'
        profile.snr = struct( ...
            'evolution', -10:1:12, ...
            'coding', -10:1:12, ...
            'detector', -8:1:10, ...
            'estimation', -8:1:10, ...
            'channel', -10:1:12, ...
            'fix', -8:1:10);
        profile.maxFrames = 28;
        profile.minErrorBits = 180;
        profile.minBlockErrors = 8;
        profile.repeatCount = 20;

    otherwise
        profile.snr = struct( ...
            'evolution', -8:2:10, ...
            'coding', -8:2:10, ...
            'detector', -6:2:10, ...
            'estimation', -6:2:10, ...
            'channel', -8:2:12, ...
            'fix', -6:2:8);
        profile.maxFrames = 8;
        profile.minErrorBits = 60;
        profile.minBlockErrors = 4;
        profile.repeatCount = 10;
end
end

function cfg = suite_apply_profile(cfg, profile)
cfg.maxFrames = profile.maxFrames;
cfg.minErrorBits = profile.minErrorBits;
cfg.minBlockErrors = profile.minBlockErrors;
cfg.debug.captureFrame = false;
cfg.channel.model = 'tdl';
cfg.csiMode = 'lmmse2d';
cfg.detectorMode = 'mmse';
cfg.llr.mode = 'maxlog';
cfg = suite_refresh_cfg(cfg);
end

function groupData = suite_run_and_save_group(ctx, groupName)
groupData = suite_execute_group(ctx, groupName);
groupData.meta.mode = ctx.mode;
groupData.meta.generatedAt = datestr(now, 31);
groupData.meta.resultRoot = ctx.resultRoot;

suite_save_group_outputs(ctx, groupData);
suite_plot_group_data(ctx, groupData);
end

function groupData = suite_plot_saved_group(ctx, groupName)
loaded = load(fullfile(ctx.matDir, [groupName '_results.mat']), 'groupData');
groupData = loaded.groupData;
suite_plot_group_data(ctx, groupData);
end

function groupData = suite_execute_group(ctx, groupName)
switch lower(groupName)
    case 'evolution'
        groupData = suite_experiment_evolution(ctx);
    case 'coding'
        groupData = suite_experiment_coding(ctx);
    case 'detector'
        groupData = suite_experiment_detector(ctx);
    case 'estimation'
        groupData = suite_experiment_estimation(ctx);
    case 'channel_model'
        groupData = suite_experiment_channel_model(ctx);
    case 'ideal_fix'
        groupData = suite_experiment_ideal_fix(ctx);
    case 'robustness'
        groupData = suite_experiment_robustness(ctx);
    case 'repeatability'
        groupData = suite_experiment_repeatability(ctx);
    otherwise
        error('Unsupported experiment group: %s', groupName);
end
end

function suite_plot_group_data(ctx, groupData)
switch lower(groupData.name)
    case 'evolution'
        suite_plot_evolution(ctx, groupData);
    case 'coding'
        suite_plot_coding(ctx, groupData);
    case 'detector'
        suite_plot_detector(ctx, groupData);
    case 'estimation'
        suite_plot_estimation(ctx, groupData);
    case 'channel_model'
        suite_plot_channel_model(ctx, groupData);
    case 'ideal_fix'
        suite_plot_ideal_fix(ctx, groupData);
    case 'robustness'
        suite_plot_robustness(ctx, groupData);
    case 'repeatability'
        suite_plot_repeatability(ctx, groupData);
end
end

function suite_save_group_outputs(ctx, groupData)
save(fullfile(ctx.matDir, [groupData.name '_results.mat']), 'groupData');

if isfield(groupData, 'metricTable') && istable(groupData.metricTable)
    writetable(groupData.metricTable, fullfile(ctx.tableDir, [groupData.name '_metrics.csv']));
end

if isfield(groupData, 'extraTables')
    tableNames = fieldnames(groupData.extraTables);
    for i = 1:numel(tableNames)
        tableValue = groupData.extraTables.(tableNames{i});
        if istable(tableValue)
            writetable(tableValue, fullfile(ctx.tableDir, [groupData.name '_' tableNames{i} '.csv']));
        end
    end
end
end

function groupData = suite_experiment_evolution(ctx)
cases = [
    suite_case('key','stage1_basic_uncoded', 'label','阶段1 基础未编码', ...
        'note','基础未编码 + AWGN + Ideal CSI + ZF，用于建立最简系统基线。', ...
        'codec','none', 'interleaved',false, 'soft',false, ...
        'csiMode','ideal', 'detector','zf', 'llrMode','approx', ...
        'channelModel','awgn')
    suite_case('key','stage2_conv_hard', 'label','阶段2 卷积码+硬判决', ...
        'note','在阶段1基础上加入卷积码与硬判决 Viterbi，用于展示最早的编码增益。', ...
        'codec','conv', 'interleaved',false, 'soft',false, ...
        'csiMode','ideal', 'detector','zf', 'llrMode','approx', ...
        'channelModel','awgn')
    suite_case('key','stage3_conv_soft', 'label','阶段3 卷积码+软判决', ...
        'note','保持理想前端，仅把硬判决替换为软判决，用于突出软信息收益。', ...
        'codec','conv', 'interleaved',false, 'soft',true, ...
        'csiMode','ideal', 'detector','zf', 'llrMode','approx', ...
        'channelModel','awgn')
    suite_case('key','stage4_full_chain', 'label','阶段4 完整接收链', ...
        'note','引入导频、频率选择性信道、LS 信道估计、交织和 MMSE 检测，体现完整工程链路。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ls', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','stage5_final_enhanced', 'label','阶段5 最终增强版', ...
        'note','在完整接收链基础上加入 LMMSE2D、NR-LDPC、多指标统计与 Ideal CSI 修复。', ...
        'codec','nrldpc', 'interleaved',true, 'soft',true, ...
        'csiMode','lmmse2d', 'detector','mmse', 'llrMode','maxlog', ...
        'channelModel','tdl')
];

bundle = suite_run_case_sweep(ctx, 'evolution', cases, ctx.profile.snr.evolution);
gainTable = suite_build_module_gain_table(bundle, cases, ctx.targetBer);
stageProfileTable = suite_build_stage_profile_table(bundle, cases, ctx.referenceSnr);

groupData = struct();
groupData.name = 'evolution';
groupData.cases = cases;
groupData.snrVec = bundle.snrVec;
groupData.metricTable = bundle.table;
groupData.berMatrix = bundle.berMatrix;
groupData.blerMatrix = bundle.blerMatrix;
groupData.nmseMatrix = bundle.nmseMatrix;
groupData.runtimeMatrix = bundle.runtimeMatrix;
groupData.summary.targetBer = ctx.targetBer;
groupData.summary.referenceSnr = ctx.referenceSnr;
groupData.extraTables = struct( ...
    'module_gain', gainTable, ...
    'stage_profile', stageProfileTable);
end

function groupData = suite_experiment_coding(ctx)
cases = [
    suite_case('key','uncoded', 'label','未编码', ...
        'note','使用增强前端固定住接收链，仅观察未编码链路性能。', ...
        'codec','none', 'interleaved',false, 'soft',false, ...
        'csiMode','lmmse2d', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','conv_hard', 'label','卷积码+硬判决', ...
        'note','卷积码 + 硬判决 Viterbi。', ...
        'codec','conv', 'interleaved',true, 'soft',false, ...
        'csiMode','lmmse2d', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','conv_soft', 'label','卷积码+软判决', ...
        'note','卷积码 + 软判决 Viterbi。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','lmmse2d', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','nr_ldpc', 'label','NR-LDPC', ...
        'note','NR-LDPC 作为最终增强编码链。', ...
        'codec','nrldpc', 'interleaved',true, 'soft',true, ...
        'csiMode','lmmse2d', 'detector','mmse', 'llrMode','maxlog', ...
        'channelModel','tdl')
];

bundle = suite_run_case_sweep(ctx, 'coding', cases, ctx.profile.snr.coding);
groupData = struct();
groupData.name = 'coding';
groupData.cases = cases;
groupData.snrVec = bundle.snrVec;
groupData.metricTable = bundle.table;
groupData.berMatrix = bundle.berMatrix;
groupData.blerMatrix = bundle.blerMatrix;
groupData.nmseMatrix = bundle.nmseMatrix;
groupData.runtimeMatrix = bundle.runtimeMatrix;
groupData.extraTables = struct();
end

function groupData = suite_experiment_detector(ctx)
cases = [
    suite_case('key','ls_zf', 'label','LS + ZF', ...
        'note','基础估计器 + 线性零迫检测。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ls', 'detector','zf', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','ls_mmse', 'label','LS + MMSE', ...
        'note','基础估计器 + MMSE 检测，用于观察低中 SNR 噪声抑制收益。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ls', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','lmmse2d_zf', 'label','LMMSE2D + ZF', ...
        'note','增强估计器 + ZF。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','lmmse2d', 'detector','zf', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','lmmse2d_mmse', 'label','LMMSE2D + MMSE', ...
        'note','增强估计器 + MMSE，作为检测器对比中的最强组合。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','lmmse2d', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
];

bundle = suite_run_case_sweep(ctx, 'detector', cases, ctx.profile.snr.detector);
snapshot = suite_capture_detector_snapshot(ctx);

groupData = struct();
groupData.name = 'detector';
groupData.cases = cases;
groupData.snrVec = bundle.snrVec;
groupData.metricTable = bundle.table;
groupData.berMatrix = bundle.berMatrix;
groupData.blerMatrix = bundle.blerMatrix;
groupData.nmseMatrix = bundle.nmseMatrix;
groupData.runtimeMatrix = bundle.runtimeMatrix;
groupData.snapshot = snapshot;
groupData.extraTables = struct();
end

function groupData = suite_experiment_estimation(ctx)
cases = [
    suite_case('key','ideal_csi', 'label','Ideal CSI', ...
        'note','理论上界参考链。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ideal', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','ls', 'label','LS', ...
        'note','导频驱动的 LS 信道估计。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ls', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','lmmse2d', 'label','LMMSE2D', ...
        'note','在 LS 基础上加入二维 Wiener 平滑。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','lmmse2d', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
];

bundle = suite_run_case_sweep(ctx, 'estimation', cases, ctx.profile.snr.estimation);
heatmapData = suite_capture_estimation_snapshot(ctx);

groupData = struct();
groupData.name = 'estimation';
groupData.cases = cases;
groupData.snrVec = bundle.snrVec;
groupData.metricTable = bundle.table;
groupData.berMatrix = bundle.berMatrix;
groupData.blerMatrix = bundle.blerMatrix;
groupData.nmseMatrix = bundle.nmseMatrix;
groupData.runtimeMatrix = bundle.runtimeMatrix;
groupData.snapshot = heatmapData;
groupData.extraTables = struct();
end

function groupData = suite_experiment_channel_model(ctx)
cases = [
    suite_case('key','awgn', 'label','AWGN', ...
        'note','无衰落噪声信道，用于剥离信道频率选择性影响。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ls', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','awgn')
    suite_case('key','flat_rayleigh', 'label','平坦 Rayleigh', ...
        'note','平坦衰落，考察只随帧变化的 MIMO 衰落。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ls', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','flat-rayleigh')
    suite_case('key','freq_selective_tdl', 'label','频率选择性多径 Rayleigh/TDL-C', ...
        'note','完整频率选择性多径信道。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ls', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
];

bundle = suite_run_case_sweep(ctx, 'channel_model', cases, ctx.profile.snr.channel);
groupData = struct();
groupData.name = 'channel_model';
groupData.cases = cases;
groupData.snrVec = bundle.snrVec;
groupData.metricTable = bundle.table;
groupData.berMatrix = bundle.berMatrix;
groupData.blerMatrix = bundle.blerMatrix;
groupData.nmseMatrix = bundle.nmseMatrix;
groupData.runtimeMatrix = bundle.runtimeMatrix;
groupData.extraTables = struct();
end

function groupData = suite_experiment_ideal_fix(ctx)
cases = [
    suite_case('key','ideal_before_fix', 'label','修复前 Ideal CSI', ...
        'note','通过对 Ideal CSI 引入频域/时域错位，复现实验前的对齐异常。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ideal-legacy', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','ideal_after_fix', 'label','修复后 Ideal CSI', ...
        'note','当前版本使用与接收资源网格严格对齐的 Ideal CSI。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ideal', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
];

bundle = suite_run_case_sweep(ctx, 'ideal_fix', cases, ctx.profile.snr.fix);
groupData = struct();
groupData.name = 'ideal_fix';
groupData.cases = cases;
groupData.snrVec = bundle.snrVec;
groupData.metricTable = bundle.table;
groupData.berMatrix = bundle.berMatrix;
groupData.blerMatrix = bundle.blerMatrix;
groupData.nmseMatrix = bundle.nmseMatrix;
groupData.runtimeMatrix = bundle.runtimeMatrix;
groupData.extraTables = struct();
end

function groupData = suite_experiment_robustness(ctx)
baseCase = suite_case('key','robustness_base', 'label','最终增强版敏感性基线', ...
    'note','固定最终增强链，用参数扫描观察鲁棒性。', ...
    'codec','nrldpc', 'interleaved',true, 'soft',true, ...
    'csiMode','lmmse2d', 'detector','mmse', 'llrMode','maxlog', ...
    'channelModel','tdl');

rows = repmat(struct( ...
    'ParameterKey', "", ...
    'ParameterLabel', "", ...
    'Value', 0, ...
    'ValueLabel', "", ...
    'SNR_dB', 0, ...
    'BER', NaN, ...
    'BLER', NaN, ...
    'NMSE', NaN, ...
    'Frames', NaN, ...
    'RuntimeSec', NaN), 0, 1);

paramSpecs = {
    'pilot_spacing', '导频间隔', ctx.profile.robustness.pilotSpacing
    'delay_spread_ns', '多径时延扩展', ctx.profile.robustness.delaySpreadNs
    'speed_kmh', '终端速度', ctx.profile.robustness.speedKmh
};

for iparam = 1:size(paramSpecs, 1)
    paramKey = paramSpecs{iparam, 1};
    paramLabel = paramSpecs{iparam, 2};
    values = paramSpecs{iparam, 3};
    for ivalue = 1:numel(values)
        runCfg = suite_apply_case_cfg(ctx.cfgBase, baseCase);
        runCfg.seed = ctx.cfgBase.seed + 300 * iparam + ivalue;
        runCfg.channel.seed = ctx.cfgBase.channel.seed + 300 * iparam + ivalue;
        rng(runCfg.seed, 'twister');

        switch paramKey
            case 'pilot_spacing'
                runCfg.pilot.spacing = values(ivalue);
            case 'delay_spread_ns'
                runCfg.channel.delaySpread = values(ivalue) * 1e-9;
            case 'speed_kmh'
                runCfg.channel.speedKmh = values(ivalue);
        end
        runCfg = suite_refresh_cfg(runCfg);

        simMode = suite_case_to_sim_mode(baseCase);
        result = sim_mimo_stbc_ofdm(runCfg, ctx.profile.robustnessSnr, simMode);

        row = struct();
        row.ParameterKey = string(paramKey);
        row.ParameterLabel = string(paramLabel);
        row.Value = values(ivalue);
        row.ValueLabel = string(num2str(values(ivalue)));
        row.SNR_dB = ctx.profile.robustnessSnr;
        row.BER = result.ber;
        row.BLER = result.bler;
        row.NMSE = result.nmse;
        row.Frames = result.frames;
        row.RuntimeSec = result.runtimeSec;
        rows(end + 1, 1) = row; %#ok<AGROW>
    end
end

groupData = struct();
groupData.name = 'robustness';
groupData.metricTable = struct2table(rows);
groupData.extraTables = struct();
end

function groupData = suite_experiment_repeatability(ctx)
cases = [
    suite_case('key','complete_chain', 'label','完整接收链', ...
        'note','卷积码 + LS + MMSE。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ls', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','ideal_reference', 'label','Ideal 参考链', ...
        'note','理想 CSI 参考，用于对照估计误差影响。', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ideal', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','final_enhanced', 'label','最终增强版', ...
        'note','NR-LDPC + LMMSE2D + MMSE。', ...
        'codec','nrldpc', 'interleaved',true, 'soft',true, ...
        'csiMode','lmmse2d', 'detector','mmse', 'llrMode','maxlog', ...
        'channelModel','tdl')
];

rows = repmat(struct( ...
    'CaseKey', "", ...
    'CaseLabel', "", ...
    'RepeatID', 0, ...
    'SNR_dB', 0, ...
    'BER', NaN, ...
    'BLER', NaN, ...
    'NMSE', NaN, ...
    'Frames', NaN, ...
    'RuntimeSec', NaN), 0, 1);

for icase = 1:numel(cases)
    for irep = 1:ctx.profile.repeatCount
        runCfg = suite_apply_case_cfg(ctx.cfgBase, cases(icase));
        runCfg.seed = ctx.cfgBase.seed + 1000 * icase + irep;
        runCfg.channel.seed = ctx.cfgBase.channel.seed + 1000 * icase + irep;
        rng(runCfg.seed, 'twister');

        simMode = suite_case_to_sim_mode(cases(icase));
        result = sim_mimo_stbc_ofdm(runCfg, ctx.profile.repeatSnr, simMode);

        row = struct();
        row.CaseKey = string(cases(icase).key);
        row.CaseLabel = string(cases(icase).label);
        row.RepeatID = irep;
        row.SNR_dB = ctx.profile.repeatSnr;
        row.BER = result.ber;
        row.BLER = result.bler;
        row.NMSE = result.nmse;
        row.Frames = result.frames;
        row.RuntimeSec = result.runtimeSec;
        rows(end + 1, 1) = row; %#ok<AGROW>
    end
end

metricTable = struct2table(rows);
groupData = struct();
groupData.name = 'repeatability';
groupData.cases = cases;
groupData.metricTable = metricTable;
groupData.extraTables = struct('summary', suite_build_repeatability_summary(metricTable));
end

function bundle = suite_run_case_sweep(ctx, groupName, cases, snrVec)
rows = repmat(struct( ...
    'GroupName', "", ...
    'CaseKey', "", ...
    'CaseLabel', "", ...
    'SNR_dB', 0, ...
    'BER', NaN, ...
    'BLER', NaN, ...
    'NMSE', NaN, ...
    'Frames', NaN, ...
    'RuntimeSec', NaN, ...
    'Codec', "", ...
    'CsiMode', "", ...
    'Detector', "", ...
    'ChannelModel', ""), 0, 1);

for icase = 1:numel(cases)
    for isnr = 1:numel(snrVec)
        runCfg = suite_apply_case_cfg(ctx.cfgBase, cases(icase));
        runCfg.seed = ctx.cfgBase.seed + 100 * isnr;
        runCfg.channel.seed = ctx.cfgBase.channel.seed + 100 * isnr;
        rng(runCfg.seed, 'twister');

        simMode = suite_case_to_sim_mode(cases(icase));
        result = sim_mimo_stbc_ofdm(runCfg, snrVec(isnr), simMode);

        row = struct();
        row.GroupName = string(groupName);
        row.CaseKey = string(cases(icase).key);
        row.CaseLabel = string(cases(icase).label);
        row.SNR_dB = snrVec(isnr);
        row.BER = result.ber;
        row.BLER = result.bler;
        row.NMSE = result.nmse;
        row.Frames = result.frames;
        row.RuntimeSec = result.runtimeSec;
        row.Codec = string(cases(icase).codec);
        row.CsiMode = string(cases(icase).csiMode);
        row.Detector = string(cases(icase).detector);
        row.ChannelModel = string(cases(icase).channelModel);
        rows(end + 1, 1) = row; %#ok<AGROW>
    end
end

tableData = struct2table(rows);
[berMatrix, blerMatrix, nmseMatrix, runtimeMatrix] = suite_metric_matrices(tableData, cases, snrVec);

bundle = struct();
bundle.table = tableData;
bundle.snrVec = snrVec;
bundle.berMatrix = berMatrix;
bundle.blerMatrix = blerMatrix;
bundle.nmseMatrix = nmseMatrix;
bundle.runtimeMatrix = runtimeMatrix;
end

function [berMatrix, blerMatrix, nmseMatrix, runtimeMatrix] = suite_metric_matrices(tableData, cases, snrVec)
numCases = numel(cases);
numSnr = numel(snrVec);
berMatrix = NaN(numCases, numSnr);
blerMatrix = NaN(numCases, numSnr);
nmseMatrix = NaN(numCases, numSnr);
runtimeMatrix = NaN(numCases, numSnr);

for icase = 1:numel(cases)
    for isnr = 1:numel(snrVec)
        mask = strcmp(tableData.CaseKey, string(cases(icase).key)) & tableData.SNR_dB == snrVec(isnr);
        if any(mask)
            berMatrix(icase, isnr) = tableData.BER(mask);
            blerMatrix(icase, isnr) = tableData.BLER(mask);
            nmseMatrix(icase, isnr) = tableData.NMSE(mask);
            runtimeMatrix(icase, isnr) = tableData.RuntimeSec(mask);
        end
    end
end
end

function cfg = suite_apply_case_cfg(cfg, caseSpec)
cfg.csiMode = caseSpec.csiMode;
cfg.detectorMode = caseSpec.detector;
cfg.llr.mode = caseSpec.llrMode;
cfg.channel.model = caseSpec.channelModel;

if ~isempty(caseSpec.channelProfile)
    cfg.channel.profile = caseSpec.channelProfile;
end
if ~isempty(caseSpec.pilotSpacing)
    cfg.pilot.spacing = caseSpec.pilotSpacing;
end
if ~isempty(caseSpec.delaySpread)
    cfg.channel.delaySpread = caseSpec.delaySpread;
end
if ~isempty(caseSpec.speedKmh)
    cfg.channel.speedKmh = caseSpec.speedKmh;
end

cfg = suite_refresh_cfg(cfg);
end

function simMode = suite_case_to_sim_mode(caseSpec)
simMode = struct( ...
    'name', caseSpec.key, ...
    'codec', caseSpec.codec, ...
    'coded', ~strcmp(caseSpec.codec, 'none'), ...
    'interleaved', caseSpec.interleaved, ...
    'soft', caseSpec.soft, ...
    'csiMode', caseSpec.csiMode, ...
    'detector', caseSpec.detector, ...
    'llrMode', caseSpec.llrMode, ...
    'label', caseSpec.label);
end

function cfg = suite_refresh_cfg(cfg)
cfg.channel.maxDoppler = suite_kmh_to_doppler(cfg.channel.speedKmh, cfg.channel.fc);

cfg.pilotIdx = 1:cfg.pilot.spacing:cfg.Nfft;
cfg.dataIdx = setdiff(1:cfg.Nfft, cfg.pilotIdx);
cfg.numStbcPairs = cfg.numOFDMSymbols / 2;
cfg.numPilotSubcarriers = numel(cfg.pilotIdx);
cfg.numDataSubcarriers = numel(cfg.dataIdx);
cfg.codedBitsPerFrame = 2 * cfg.numDataSubcarriers * cfg.numStbcPairs;
cfg.infoBitsPerFrameUncoded = cfg.codedBitsPerFrame;
cfg.infoBitsPerFrameCoded = floor(cfg.codedBitsPerFrame / 2);

cfg.ldpc.transportBlockSize = suite_choose_ldpc_tbs(cfg.codedBitsPerFrame, cfg.ldpc.targetCodeRate);
if cfg.ldpc.use5GToolbox
    cfg.ldpc.info = nrDLSCHInfo(cfg.ldpc.transportBlockSize, cfg.ldpc.targetCodeRate);
    cfg.ldpc.crcPolynomial = cfg.ldpc.info.CRC;
else
    cfg.ldpc.info = struct();
    cfg.ldpc.crcPolynomial = '24A';
end

switch lower(cfg.channel.model)
    case {'awgn', 'flat-rayleigh'}
        cfg.channel.pathDelays = 0;
        cfg.channel.averagePathGains = 0;
    otherwise
        [cfg.channel.pathDelays, cfg.channel.averagePathGains] = suite_get_channel_profile(cfg);
end
end

function tbs = suite_choose_ldpc_tbs(codedBitsPerFrame, targetRate)
nominal = max(24, floor(codedBitsPerFrame * targetRate) - 24);
tbs = 8 * floor(nominal / 8);
if tbs < 24
    tbs = 24;
end
end

function fd = suite_kmh_to_doppler(speedKmh, fc)
c = physconst('lightspeed');
fd = (speedKmh / 3.6) / c * fc;
end

function [pathDelays, averagePathGains] = suite_get_channel_profile(cfg)
if cfg.channel.use5GToolbox
    ch = nrTDLChannel;
    ch.DelayProfile = cfg.channel.profile;
    ch.DelaySpread = cfg.channel.delaySpread;
    ch.MaximumDopplerShift = cfg.channel.maxDoppler;
    ch.SampleRate = cfg.sampleRate;
    ch.NumTransmitAntennas = cfg.numTx;
    ch.NumReceiveAntennas = cfg.numRx;
    ch.NormalizePathGains = cfg.channel.normalizePathGains;
    ch.NormalizeChannelOutputs = cfg.channel.normalizeChannelOutputs;
    infoStruct = info(ch);
    pathDelays = infoStruct.PathDelays(:);
    averagePathGains = infoStruct.AveragePathGains(:);
else
    pathDelays = (0:cfg.numTx + cfg.numRx - 1).' * (cfg.channel.delaySpread / 4);
    averagePathGains = [0; -3; -6; -9];
end
end

function spec = suite_case(varargin)
spec = struct( ...
    'key', '', ...
    'label', '', ...
    'note', '', ...
    'codec', 'conv', ...
    'interleaved', true, ...
    'soft', true, ...
    'csiMode', 'ls', ...
    'detector', 'mmse', ...
    'llrMode', 'approx', ...
    'channelModel', 'tdl', ...
    'channelProfile', '', ...
    'pilotSpacing', [], ...
    'delaySpread', [], ...
    'speedKmh', []);

for i = 1:2:numel(varargin)
    spec.(varargin{i}) = varargin{i + 1};
end
end

function gainTable = suite_build_module_gain_table(bundle, cases, targetBer)
moduleNames = [
    "加入卷积码+硬判决"
    "硬判决升级为软判决"
    "加入完整接收链"
    "LMMSE2D + NR-LDPC"
];

rows = repmat(struct( ...
    'FromStage', "", ...
    'ToStage', "", ...
    'ModuleName', "", ...
    'TargetBER', NaN, ...
    'RequiredSNRFrom_dB', NaN, ...
    'RequiredSNRTo_dB', NaN, ...
    'SNRGain_dB', NaN), 0, 1);

for i = 2:numel(cases)
    prevSnr = suite_estimate_snr_at_target(bundle.snrVec, bundle.berMatrix(i - 1, :), targetBer);
    currSnr = suite_estimate_snr_at_target(bundle.snrVec, bundle.berMatrix(i, :), targetBer);

    row = struct();
    row.FromStage = string(cases(i - 1).label);
    row.ToStage = string(cases(i).label);
    row.ModuleName = moduleNames(i - 1);
    row.TargetBER = targetBer;
    row.RequiredSNRFrom_dB = prevSnr;
    row.RequiredSNRTo_dB = currSnr;
    row.SNRGain_dB = prevSnr - currSnr;
    rows(end + 1, 1) = row; %#ok<AGROW>
end

gainTable = struct2table(rows);
end

function snrPoint = suite_estimate_snr_at_target(snrVec, metricCurve, targetMetric)
metricCurve = metricCurve(:).';
valid = isfinite(metricCurve) & metricCurve > 0;
snrPoint = NaN;
if ~any(valid)
    return;
end

snrValid = snrVec(valid);
metricValid = metricCurve(valid);
for i = 1:numel(metricValid) - 1
    left = metricValid(i);
    right = metricValid(i + 1);
    if (left >= targetMetric && right <= targetMetric) || (left <= targetMetric && right >= targetMetric)
        snrPoint = interp1(log10([left right]), [snrValid(i) snrValid(i + 1)], log10(targetMetric));
        return;
    end
end

[~, idx] = min(abs(log10(metricValid) - log10(targetMetric)));
snrPoint = snrValid(idx);
end

function stageTable = suite_build_stage_profile_table(bundle, cases, referenceSnr)
rows = repmat(struct( ...
    'Stage', "", ...
    'CaseKey', "", ...
    'ReferenceSNR_dB', 0, ...
    'BER_Ref', NaN, ...
    'BLER_Ref', NaN, ...
    'NMSE_Ref', NaN, ...
    'AverageRuntime_s', NaN, ...
    'ComplexityIndex', NaN, ...
    'WorkloadIndex', NaN, ...
    'CapabilityIndex', NaN), 0, 1);

for i = 1:numel(cases)
    row = struct();
    row.Stage = string(cases(i).label);
    row.CaseKey = string(cases(i).key);
    row.ReferenceSNR_dB = referenceSnr;
    row.BER_Ref = suite_metric_at_snr(bundle.snrVec, bundle.berMatrix(i, :), referenceSnr);
    row.BLER_Ref = suite_metric_at_snr(bundle.snrVec, bundle.blerMatrix(i, :), referenceSnr);
    row.NMSE_Ref = suite_metric_at_snr(bundle.snrVec, bundle.nmseMatrix(i, :), referenceSnr);
    row.AverageRuntime_s = mean(bundle.runtimeMatrix(i, :), 'omitnan');
    row.ComplexityIndex = suite_compute_complexity_score(cases(i));
    row.WorkloadIndex = suite_compute_workload_score(cases(i));
    row.CapabilityIndex = suite_compute_capability_score(cases(i));
    rows(end + 1, 1) = row; %#ok<AGROW>
end

stageTable = struct2table(rows);
end

function score = suite_compute_complexity_score(caseSpec)
score = 1.0;

switch lower(caseSpec.channelModel)
    case 'awgn'
        score = score + 0.1;
    case 'flat-rayleigh'
        score = score + 0.4;
    otherwise
        score = score + 1.0;
end

switch lower(caseSpec.codec)
    case 'none'
        score = score + 0.0;
    case 'conv'
        score = score + 0.8;
    otherwise
        score = score + 1.8;
end

if caseSpec.interleaved
    score = score + 0.3;
end
if caseSpec.soft
    score = score + 0.4;
end

switch lower(caseSpec.csiMode)
    case 'ideal'
        score = score + 0.1;
    case {'ideal-legacy', 'ideal_legacy'}
        score = score + 0.1;
    case 'ls'
        score = score + 0.9;
    otherwise
        score = score + 1.6;
end

if strcmpi(caseSpec.detector, 'mmse')
    score = score + 0.5;
else
    score = score + 0.2;
end
end

function score = suite_compute_workload_score(caseSpec)
score = suite_compute_complexity_score(caseSpec);
if strcmpi(caseSpec.codec, 'nrldpc')
    score = score + 0.6;
end
if strcmpi(caseSpec.csiMode, 'lmmse2d')
    score = score + 0.5;
end
end

function score = suite_compute_capability_score(caseSpec)
score = 0.2;

if ~strcmpi(caseSpec.codec, 'none')
    score = score + 0.15;
end
if caseSpec.soft
    score = score + 0.10;
end
if caseSpec.interleaved
    score = score + 0.10;
end
if any(strcmpi(caseSpec.csiMode, {'ls', 'lmmse2d'}))
    score = score + 0.15;
end
if strcmpi(caseSpec.csiMode, 'lmmse2d')
    score = score + 0.10;
end
if strcmpi(caseSpec.detector, 'mmse')
    score = score + 0.10;
end
if strcmpi(caseSpec.channelModel, 'tdl')
    score = score + 0.10;
end
if strcmpi(caseSpec.codec, 'nrldpc')
    score = score + 0.10;
end

score = min(score, 1.0);
end

function value = suite_metric_at_snr(snrVec, metricCurve, referenceSnr)
match = find(snrVec == referenceSnr, 1, 'first');
if isempty(match)
    [~, idx] = min(abs(snrVec - referenceSnr));
else
    idx = match;
end
value = metricCurve(idx);
end

function snapshot = suite_capture_detector_snapshot(ctx)
cases = [
    suite_case('key','ls_zf_snap', 'label','LS + ZF', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ls', 'detector','zf', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','ls_mmse_snap', 'label','LS + MMSE', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ls', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','lmmse2d_mmse_snap', 'label','LMMSE2D + MMSE', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','lmmse2d', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
];

traces = cell(numel(cases), 1);
for i = 1:numel(cases)
    runCfg = suite_apply_case_cfg(ctx.cfgBase, cases(i));
    runCfg.maxFrames = 1;
    runCfg.minErrorBits = 1;
    runCfg.minBlockErrors = 1;
    runCfg.debug.captureFrame = true;
    rng(ctx.cfgBase.seed, 'twister');
    result = sim_mimo_stbc_ofdm(runCfg, ctx.profile.snapshotSnr, suite_case_to_sim_mode(cases(i)));
    traces{i} = result.debug;
end

snapshot = struct();
snapshot.snr_dB = ctx.profile.snapshotSnr;
snapshot.preEqSymbols = traces{1}.preEqSymbols(:);
snapshot.lsZfSymbols = traces{1}.symHat(:);
snapshot.lsMmseSymbols = traces{2}.symHat(:);
snapshot.lmmseMmseSymbols = traces{3}.symHat(:);
end

function snapshot = suite_capture_estimation_snapshot(ctx)
cases = [
    suite_case('key','ls_mmse_heat', 'label','LS + MMSE', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','ls', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
    suite_case('key','lmmse2d_mmse_heat', 'label','LMMSE2D + MMSE', ...
        'codec','conv', 'interleaved',true, 'soft',true, ...
        'csiMode','lmmse2d', 'detector','mmse', 'llrMode','approx', ...
        'channelModel','tdl')
];

traces = cell(numel(cases), 1);
for i = 1:numel(cases)
    runCfg = suite_apply_case_cfg(ctx.cfgBase, cases(i));
    runCfg.maxFrames = 1;
    runCfg.minErrorBits = 1;
    runCfg.minBlockErrors = 1;
    runCfg.debug.captureFrame = true;
    rng(ctx.cfgBase.seed, 'twister');
    result = sim_mimo_stbc_ofdm(runCfg, ctx.profile.snapshotSnr, suite_case_to_sim_mode(cases(i)));
    traces{i} = result.debug;
end

snapshot = struct();
snapshot.snr_dB = ctx.profile.snapshotSnr;
snapshot.Htrue = traces{1}.Htrue;
snapshot.Hls = traces{1}.Hhat;
snapshot.Hlmmse2d = traces{2}.Hhat;
end

function summaryTable = suite_build_repeatability_summary(tableData)
caseList = unique(tableData.CaseLabel);
rows = repmat(struct( ...
    'CaseLabel', "", ...
    'BER_Mean', NaN, ...
    'BER_Std', NaN, ...
    'BLER_Mean', NaN, ...
    'BLER_Std', NaN, ...
    'NMSE_Mean', NaN, ...
    'NMSE_Std', NaN), 0, 1);

for i = 1:numel(caseList)
    mask = strcmp(tableData.CaseLabel, caseList(i));
    row = struct();
    row.CaseLabel = caseList(i);
    row.BER_Mean = mean(tableData.BER(mask), 'omitnan');
    row.BER_Std = std(tableData.BER(mask), 0, 'omitnan');
    row.BLER_Mean = mean(tableData.BLER(mask), 'omitnan');
    row.BLER_Std = std(tableData.BLER(mask), 0, 'omitnan');
    row.NMSE_Mean = mean(tableData.NMSE(mask), 'omitnan');
    row.NMSE_Std = std(tableData.NMSE(mask), 0, 'omitnan');
    rows(end + 1, 1) = row; %#ok<AGROW>
end

summaryTable = struct2table(rows);
end

function suite_plot_evolution(ctx, groupData)
cases = groupData.cases;
labels = suite_case_labels(cases);

suite_plot_metric_curves(ctx, groupData.snrVec, groupData.berMatrix, labels, ...
    '五阶段系统演进 BER 对比', 'BER', ...
    'evolution_ber_vs_snr.png', ...
    '该图展示系统从基础未编码到最终增强版的 BER 演进过程，重点说明每一步模块升级带来的总体误码率下降。');

suite_plot_metric_heatmap(ctx, groupData.snrVec, labels, groupData.berMatrix, ...
    '系统版本-信噪比 BER 热力图', 'BER', ...
    'evolution_ber_heatmap.png', ...
    '该图把阶段演进结果压缩为热力图，颜色越冷表示 BER 越低，可直观看出不同阶段在各个 SNR 区间的性能层级。');

gainTable = groupData.extraTables.module_gain;
suite_plot_module_gain_bar(ctx, gainTable, ...
    '模块贡献对应的 SNR 增益', ...
    'evolution_module_gain_bar.png', ...
    '该图以目标 BER 为参照，统计相邻阶段之间所需 SNR 的下降量，用来量化各模块的贡献来源。');

profileTable = groupData.extraTables.stage_profile;
suite_plot_tradeoff(ctx, profileTable, ...
    '复杂度-性能折中图', ...
    'evolution_tradeoff.png', ...
    '横轴使用平均单点仿真时间刻画复杂度成本，纵轴使用参考 SNR 下的 BER 刻画性能，展示工程收益与开销之间的折中。');

suite_plot_route_map(ctx, profileTable, ...
    '系统演进路线图', ...
    'evolution_route_map.png', ...
    '该图以路线图方式梳理每个阶段新增的关键模块、工程工作量和系统定位，适合用于报告中的方案演进说明。');

suite_plot_radar(ctx, profileTable, ...
    '基础版 / 中间版 / 最终版综合雷达图', ...
    'evolution_radar.png', ...
    '该图为归一化综合评分，既利用仿真数据，也结合工程复杂度与能力覆盖度，用于对比基础版、中间版与最终版的整体取舍。');
end

function suite_plot_coding(ctx, groupData)
labels = suite_case_labels(groupData.cases);
suite_plot_metric_curves(ctx, groupData.snrVec, groupData.berMatrix, labels, ...
    '编码链 BER 瀑布图', 'BER', ...
    'coding_ber_waterfall.png', ...
    '该图对比未编码、卷积码硬判决、卷积码软判决和 NR-LDPC 的 BER 曲线，用于突出编码链升级带来的瀑布区左移。');

suite_plot_metric_curves(ctx, groupData.snrVec, groupData.blerMatrix, labels, ...
    '编码链 BLER 曲线', 'BLER', ...
    'coding_bler_curve.png', ...
    '该图从块错误率角度观察不同编码方案的稳定性差异，尤其适合解释最终系统在整帧层面的收益。');
end

function suite_plot_detector(ctx, groupData)
labels = suite_case_labels(groupData.cases);
suite_plot_metric_curves(ctx, groupData.snrVec, groupData.berMatrix, labels, ...
    '检测器对比 BER 曲线', 'BER', ...
    'detector_ber_vs_snr.png', ...
    '该图比较 ZF 与 MMSE 在 LS 和 LMMSE2D 两种估计器条件下的 BER，说明检测器与估计器之间的耦合关系。');

suite_plot_metric_curves(ctx, groupData.snrVec, groupData.blerMatrix, labels, ...
    '检测器对比 BLER 曲线', 'BLER', ...
    'detector_bler_vs_snr.png', ...
    '该图以 BLER 观察检测器差异，能更清楚地体现 MMSE 在低中 SNR 区域对整帧可靠性的帮助。');

suite_plot_constellation_panels(ctx, groupData.snapshot, ...
    '四种接收状态的星座图对比', ...
    'detector_constellation_panels.png', ...
    '四连图依次给出均衡前、LS+ZF、LS+MMSE 和 LMMSE2D+MMSE 的星座散点，用于直观看出均衡和信道估计增强对散点收敛效果的影响。');
end

function suite_plot_estimation(ctx, groupData)
labels = suite_case_labels(groupData.cases);
suite_plot_metric_curves(ctx, groupData.snrVec, groupData.nmseMatrix, labels, ...
    '信道估计器 NMSE 曲线', 'NMSE', ...
    'estimation_nmse_curve.png', ...
    '该图定量比较 Ideal CSI、LS 和 LMMSE2D 的信道估计误差，说明增强估计器是否真正提高了 CSI 质量。');

suite_plot_metric_curves(ctx, groupData.snrVec, groupData.berMatrix, labels, ...
    '信道估计器 BER 曲线', 'BER', ...
    'estimation_ber_vs_snr.png', ...
    '该图把信道估计误差传递到最终 BER，观察 CSI 质量如何影响检测与译码效果。');

suite_plot_metric_curves(ctx, groupData.snrVec, groupData.blerMatrix, labels, ...
    '信道估计器 BLER 曲线', 'BLER', ...
    'estimation_bler_vs_snr.png', ...
    '该图用于说明信道估计器变化对整帧可靠性的影响，特别适合和 BER 曲线联合解释。');

suite_plot_channel_heatmaps(ctx, groupData.snapshot, ...
    '真实信道与估计热力图', ...
    'estimation_channel_heatmaps.png', ...
    '该图展示真实信道、LS 估计、LMMSE2D 估计以及误差图，用于解释 LMMSE2D 的优势不仅体现在 BER，也体现在二维结构恢复更平滑。');
end

function suite_plot_channel_model(ctx, groupData)
labels = suite_case_labels(groupData.cases);
suite_plot_metric_curves(ctx, groupData.snrVec, groupData.berMatrix, labels, ...
    '信道模型 BER 对比', 'BER', ...
    'channel_model_ber_vs_snr.png', ...
    '该图对比 AWGN、平坦 Rayleigh 和频率选择性多径 Rayleigh/TDL-C 的 BER，展示信道复杂度提升对系统性能的冲击。');

suite_plot_metric_curves(ctx, groupData.snrVec, groupData.nmseMatrix, labels, ...
    '信道模型 NMSE 对比', 'NMSE', ...
    'channel_model_nmse_vs_snr.png', ...
    '该图用于观察不同信道模型下信道估计难度的变化，必要时可作为 BER 差异的直接解释。');
end

function suite_plot_ideal_fix(ctx, groupData)
labels = suite_case_labels(groupData.cases);
suite_plot_metric_curves(ctx, groupData.snrVec, groupData.berMatrix, labels, ...
    'Ideal CSI 修复前后 BER 对比', 'BER', ...
    'ideal_fix_ber_vs_snr.png', ...
    '该图展示 Ideal CSI 修复前后的曲线差异，修复后曲线应重新回到理论上界参考的位置。');

suite_plot_metric_curves(ctx, groupData.snrVec, groupData.blerMatrix, labels, ...
    'Ideal CSI 修复前后 BLER 对比', 'BLER', ...
    'ideal_fix_bler_vs_snr.png', ...
    '该图从块错误率角度验证 Ideal CSI 修复是否改善了整帧译码稳定性。');
end

function suite_plot_robustness(ctx, groupData)
tableData = groupData.metricTable;
suite_plot_parameter_sensitivity(ctx, tableData, 'BER', ...
    '鲁棒性实验：BER 对参数变化的敏感性', ...
    'robustness_ber_sensitivity.png', ...
    '该图比较导频间隔、多径时延扩展和终端速度变化时的 BER，用于识别最终增强系统对关键物理参数的敏感方向。');

suite_plot_parameter_sensitivity(ctx, tableData, 'NMSE', ...
    '鲁棒性实验：NMSE 对参数变化的敏感性', ...
    'robustness_nmse_sensitivity.png', ...
    '该图比较相同参数变化下的 NMSE，从 CSI 质量角度解释 BER 变化的原因。');
end

function suite_plot_repeatability(ctx, groupData)
tableData = groupData.metricTable;
suite_plot_box_metric(ctx, tableData, 'BER', ...
    '重复实验 BER 箱线图', ...
    'repeatability_ber_boxplot.png', ...
    '该图对同一 SNR 下多次 Monte Carlo 仿真的 BER 进行箱线统计，用于展示结果离散度和偶发波动。');

suite_plot_box_metric(ctx, tableData, 'BLER', ...
    '重复实验 BLER 箱线图', ...
    'repeatability_bler_boxplot.png', ...
    '该图从块错误率角度展示多次独立仿真结果的稳定性。');

suite_plot_nmse_errorbar(ctx, groupData.extraTables.summary, ...
    '重复实验 NMSE 误差棒图', ...
    'repeatability_nmse_errorbar.png', ...
    '该图给出同一 SNR 下 NMSE 的均值与标准差，用于衡量估计质量波动范围。');
end

function suite_plot_metric_curves(ctx, snrVec, metricMatrix, labels, titleText, metricName, fileName, noteText)
fig = suite_default_figure(ctx);
ax = axes(fig);
hold(ax, 'on');

colors = lines(numel(labels));
markers = {'o', 's', '^', 'd', 'v', 'p', 'h', 'x'};
plotData = max(metricMatrix, 1e-6);

for i = 1:numel(labels)
    semilogy(ax, snrVec, plotData(i, :), ...
        'LineWidth', 1.8, ...
        'Color', colors(i, :), ...
        'Marker', markers{mod(i - 1, numel(markers)) + 1}, ...
        'MarkerSize', 7, ...
        'DisplayName', labels{i});
end

grid(ax, 'on');
grid(ax, 'minor');
xlabel(ax, '信噪比 SNR (dB)', 'FontName', ctx.fontName, 'FontWeight', 'bold');
ylabel(ax, metricName, 'FontName', ctx.fontName, 'FontWeight', 'bold');
title(ax, titleText, 'FontName', ctx.fontName, 'FontWeight', 'bold');
legend(ax, 'Location', 'southwest', 'FontName', ctx.fontName, 'NumColumns', min(2, numel(labels)));
set(ax, 'FontName', ctx.fontName, 'FontSize', 11, 'LineWidth', 1.0, 'YScale', 'log');

suite_add_caption(fig, noteText, ctx);
suite_export_figure(fig, fullfile(ctx.figureDir, fileName));
suite_append_figure_note(ctx, fileName, noteText);
close(fig);
end

function suite_plot_metric_heatmap(ctx, snrVec, labels, metricMatrix, titleText, metricName, fileName, noteText)
fig = suite_default_figure(ctx);
ax = axes(fig);
imagesc(ax, snrVec, 1:numel(labels), log10(max(metricMatrix, 1e-6)));
colormap(ax, parula(256));
colorbarHandle = colorbar(ax);
colorbarHandle.Label.String = ['log_{10}(' metricName ')'];
colorbarHandle.Label.FontName = ctx.fontName;

yticks(ax, 1:numel(labels));
yticklabels(ax, labels);
xlabel(ax, '信噪比 SNR (dB)', 'FontName', ctx.fontName, 'FontWeight', 'bold');
ylabel(ax, '系统版本/配置', 'FontName', ctx.fontName, 'FontWeight', 'bold');
title(ax, titleText, 'FontName', ctx.fontName, 'FontWeight', 'bold');
set(ax, 'FontName', ctx.fontName, 'FontSize', 11, 'YDir', 'normal');

suite_add_caption(fig, noteText, ctx);
suite_export_figure(fig, fullfile(ctx.figureDir, fileName));
suite_append_figure_note(ctx, fileName, noteText);
close(fig);
end

function suite_plot_module_gain_bar(ctx, gainTable, titleText, fileName, noteText)
fig = suite_default_figure(ctx);
ax = axes(fig);
bar(ax, gainTable.SNRGain_dB, 'FaceColor', [0.20 0.55 0.78]);
xticks(ax, 1:height(gainTable));
xticklabels(ax, cellstr(gainTable.ModuleName));
xtickangle(ax, 20);
ylabel(ax, 'SNR 增益 (dB)', 'FontName', ctx.fontName, 'FontWeight', 'bold');
title(ax, titleText, 'FontName', ctx.fontName, 'FontWeight', 'bold');
grid(ax, 'on');
set(ax, 'FontName', ctx.fontName, 'FontSize', 11, 'LineWidth', 1.0);

for i = 1:height(gainTable)
    text(i, gainTable.SNRGain_dB(i), sprintf('%.2f', gainTable.SNRGain_dB(i)), ...
        'Parent', ax, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
        'FontName', ctx.fontName);
end

suite_add_caption(fig, noteText, ctx);
suite_export_figure(fig, fullfile(ctx.figureDir, fileName));
suite_append_figure_note(ctx, fileName, noteText);
close(fig);
end

function suite_plot_tradeoff(ctx, profileTable, titleText, fileName, noteText)
fig = suite_default_figure(ctx);
ax = axes(fig);
hold(ax, 'on');

x = profileTable.AverageRuntime_s;
y = max(profileTable.BER_Ref, 1e-6);
sizeData = 80 + 30 * profileTable.WorkloadIndex;
scatter(ax, x, y, sizeData, profileTable.ComplexityIndex, 'filled');
set(ax, 'YScale', 'log');
colormap(ax, turbo(256));
cb = colorbar(ax);
cb.Label.String = '复杂度指数';
cb.Label.FontName = ctx.fontName;

for i = 1:height(profileTable)
    text(x(i), y(i), ['  ' char(profileTable.Stage(i))], ...
        'Parent', ax, 'FontName', ctx.fontName, 'FontSize', 10);
end

grid(ax, 'on');
xlabel(ax, '平均单点仿真时间 (s)', 'FontName', ctx.fontName, 'FontWeight', 'bold');
ylabel(ax, sprintf('参考 SNR = %d dB 时的 BER', profileTable.ReferenceSNR_dB(1)), ...
    'FontName', ctx.fontName, 'FontWeight', 'bold');
title(ax, titleText, 'FontName', ctx.fontName, 'FontWeight', 'bold');
set(ax, 'FontName', ctx.fontName, 'FontSize', 11, 'LineWidth', 1.0);

suite_add_caption(fig, noteText, ctx);
suite_export_figure(fig, fullfile(ctx.figureDir, fileName));
suite_append_figure_note(ctx, fileName, noteText);
close(fig);
end

function suite_plot_route_map(ctx, profileTable, titleText, fileName, noteText)
fig = suite_default_figure(ctx);
ax = axes(fig);
axis(ax, [0 10 0 5]);
axis(ax, 'off');
title(ax, titleText, 'FontName', ctx.fontName, 'FontWeight', 'bold');

boxWidth = 1.65;
boxHeight = 1.1;
xPositions = linspace(0.6, 8.2, height(profileTable));
moduleText = {
    '未编码 + AWGN'
    '卷积码 + 硬判决'
    '软判决 Viterbi'
    '导频 + LS + MMSE'
    'LMMSE2D + NR-LDPC'
};

for i = 1:height(profileTable)
    rectangle(ax, 'Position', [xPositions(i), 2.2, boxWidth, boxHeight], ...
        'Curvature', 0.08, ...
        'FaceColor', suite_stage_color(i), ...
        'EdgeColor', [0.2 0.2 0.2], 'LineWidth', 1.3);
    text(xPositions(i) + 0.08, 3.0, char(profileTable.Stage(i)), ...
        'Parent', ax, 'FontName', ctx.fontName, 'FontWeight', 'bold', 'FontSize', 11);
    text(xPositions(i) + 0.08, 2.72, moduleText{i}, ...
        'Parent', ax, 'FontName', ctx.fontName, 'FontSize', 10);
    text(xPositions(i) + 0.08, 2.42, sprintf('工作量指数 %.2f', profileTable.WorkloadIndex(i)), ...
        'Parent', ax, 'FontName', ctx.fontName, 'FontSize', 9);
end

for i = 1:height(profileTable) - 1
    line(ax, [xPositions(i) + boxWidth, xPositions(i + 1)], [2.75 2.75], ...
        'Color', [0.2 0.2 0.2], 'LineWidth', 1.5);
    plot(ax, xPositions(i + 1), 2.75, '>', 'Color', [0.2 0.2 0.2], ...
        'MarkerFaceColor', [0.2 0.2 0.2], 'MarkerSize', 7);
end

text(0.7, 1.15, '路线图含义：从最简可运行链路逐步增加编码、软信息、导频估计、增强估计器与现代编码，既展示性能提升，也展示工程工作量累积。', ...
    'Parent', ax, 'FontName', ctx.fontName, 'FontSize', 10);

suite_add_caption(fig, noteText, ctx);
suite_export_figure(fig, fullfile(ctx.figureDir, fileName));
suite_append_figure_note(ctx, fileName, noteText);
close(fig);
end

function suite_plot_radar(ctx, profileTable, titleText, fileName, noteText)
midIdx = find(contains(profileTable.Stage, "完整接收链"), 1, 'first');
if isempty(midIdx)
    midIdx = max(1, ceil(height(profileTable) / 2));
end
selected = [1, midIdx, height(profileTable)];
labels = {'误码性能', '块错误性能', 'CSI 质量', '鲁棒性', '复杂度效率', '工程完整度'};

berScore = suite_normalize_better_low(profileTable.BER_Ref(selected));
blerScore = suite_normalize_better_low(profileTable.BLER_Ref(selected));
csiRaw = 0.5 * suite_capability_csi_factor(profileTable.Stage(selected)) + ...
    0.5 * suite_normalize_better_low(profileTable.NMSE_Ref(selected));
robustScore = suite_capability_robust_factor(profileTable.Stage(selected));
efficiencyScore = suite_normalize_better_low(profileTable.ComplexityIndex(selected));
maturityScore = suite_normalize_better_high(profileTable.CapabilityIndex(selected));

scoreMatrix = [ ...
    berScore(:), ...
    blerScore(:), ...
    csiRaw(:), ...
    robustScore(:), ...
    efficiencyScore(:), ...
    maturityScore(:)];
theta = linspace(0, 2 * pi, numel(labels) + 1);

fig = suite_default_figure(ctx);
ax = axes(fig);
hold(ax, 'on');
axis(ax, 'equal');
axis(ax, [-1.35 1.35 -1.35 1.35]);
axis(ax, 'off');
title(ax, titleText, 'FontName', ctx.fontName, 'FontWeight', 'bold');

for r = 0.2:0.2:1.0
    plot(ax, r * cos(theta), r * sin(theta), ':', 'Color', [0.75 0.75 0.75]);
end
for i = 1:numel(labels)
    plot(ax, [0 cos(theta(i))], [0 sin(theta(i))], '-', 'Color', [0.75 0.75 0.75]);
    text(1.15 * cos(theta(i)), 1.15 * sin(theta(i)), labels{i}, ...
        'Parent', ax, 'FontName', ctx.fontName, 'HorizontalAlignment', 'center');
end

radarLabels = cellstr(profileTable.Stage(selected));
radarColors = [0.85 0.33 0.10; 0.47 0.67 0.19; 0.00 0.45 0.74];
for i = 1:size(scoreMatrix, 1)
    values = [scoreMatrix(i, :) scoreMatrix(i, 1)];
    plot(ax, values .* cos(theta), values .* sin(theta), '-', ...
        'Color', radarColors(i, :), 'LineWidth', 2.0, 'DisplayName', radarLabels{i});
    scatter(ax, values(1:end-1) .* cos(theta(1:end-1)), values(1:end-1) .* sin(theta(1:end-1)), ...
        28, radarColors(i, :), 'filled');
end

legend(ax, 'Location', 'southoutside', 'FontName', ctx.fontName, 'NumColumns', 3);

suite_add_caption(fig, noteText, ctx);
suite_export_figure(fig, fullfile(ctx.figureDir, fileName));
suite_append_figure_note(ctx, fileName, noteText);
close(fig);
end

function suite_plot_constellation_panels(ctx, snapshot, titleText, fileName, noteText)
fig = suite_default_figure(ctx);
tiledlayout(fig, 2, 2, 'Padding', 'compact', 'TileSpacing', 'compact');
titles = {'均衡前', 'LS + ZF', 'LS + MMSE', 'LMMSE2D + MMSE'};
dataList = {
    snapshot.preEqSymbols
    snapshot.lsZfSymbols
    snapshot.lsMmseSymbols
    snapshot.lmmseMmseSymbols
};

for i = 1:4
    nexttile;
    data = dataList{i};
    data = data(1:min(numel(data), 600));
    scatter(real(data), imag(data), 12, 'filled');
    grid on;
    axis equal;
    xlabel('同相分量', 'FontName', ctx.fontName);
    ylabel('正交分量', 'FontName', ctx.fontName);
    title(titles{i}, 'FontName', ctx.fontName, 'FontWeight', 'bold');
    set(gca, 'FontName', ctx.fontName, 'FontSize', 10, 'LineWidth', 1.0);
end

sgtitle(fig, titleText, 'FontName', ctx.fontName, 'FontWeight', 'bold');
suite_add_caption(fig, noteText, ctx);
suite_export_figure(fig, fullfile(ctx.figureDir, fileName));
suite_append_figure_note(ctx, fileName, noteText);
close(fig);
end

function suite_plot_channel_heatmaps(ctx, snapshot, titleText, fileName, noteText)
fig = suite_default_figure(ctx);
tiledlayout(fig, 2, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

Htrue = squeeze(snapshot.Htrue(1, 1, :, :)).';
Hls = squeeze(snapshot.Hls(1, 1, :, :)).';
Hlmmse = squeeze(snapshot.Hlmmse2d(1, 1, :, :)).';
Herr = abs(Htrue - Hlmmse);

plotList = {
    20 * log10(abs(Htrue) + 1e-6), '真实信道 |H| (dB)'
    20 * log10(abs(Hls) + 1e-6), 'LS 估计 |H| (dB)'
    20 * log10(abs(Hlmmse) + 1e-6), 'LMMSE2D 估计 |H| (dB)'
    20 * log10(Herr + 1e-6), 'LMMSE2D 误差 |H-H_{hat}| (dB)'
};

for i = 1:4
    nexttile;
    imagesc(plotList{i, 1});
    axis xy;
    colorbar;
    xlabel('子载波索引', 'FontName', ctx.fontName);
    ylabel('OFDM 符号索引', 'FontName', ctx.fontName);
    title(plotList{i, 2}, 'FontName', ctx.fontName, 'FontWeight', 'bold');
    set(gca, 'FontName', ctx.fontName, 'FontSize', 10, 'LineWidth', 1.0);
end

sgtitle(fig, titleText, 'FontName', ctx.fontName, 'FontWeight', 'bold');
suite_add_caption(fig, noteText, ctx);
suite_export_figure(fig, fullfile(ctx.figureDir, fileName));
suite_append_figure_note(ctx, fileName, noteText);
close(fig);
end

function suite_plot_parameter_sensitivity(ctx, tableData, metricName, titleText, fileName, noteText)
fig = suite_default_figure(ctx);
tiledlayout(fig, 1, 3, 'Padding', 'compact', 'TileSpacing', 'compact');

paramList = {'导频间隔', '多径时延扩展', '终端速度'};
for i = 1:numel(paramList)
    nexttile;
    mask = strcmp(tableData.ParameterLabel, string(paramList{i}));
    subset = tableData(mask, :);
    metricValues = max(subset.(metricName), 1e-6);
    plot(subset.Value, metricValues, '-o', 'LineWidth', 1.8, 'MarkerSize', 7, ...
        'Color', [0.1 0.45 0.75], 'MarkerFaceColor', [0.1 0.45 0.75]);
    grid on;
    xlabel(paramList{i}, 'FontName', ctx.fontName);
    ylabel(metricName, 'FontName', ctx.fontName);
    title(paramList{i}, 'FontName', ctx.fontName, 'FontWeight', 'bold');
    set(gca, 'YScale', 'log');
    set(gca, 'FontName', ctx.fontName, 'FontSize', 10, 'LineWidth', 1.0);
end

sgtitle(fig, titleText, 'FontName', ctx.fontName, 'FontWeight', 'bold');
suite_add_caption(fig, noteText, ctx);
suite_export_figure(fig, fullfile(ctx.figureDir, fileName));
suite_append_figure_note(ctx, fileName, noteText);
close(fig);
end

function suite_plot_box_metric(ctx, tableData, metricName, titleText, fileName, noteText)
fig = suite_default_figure(ctx);
ax = axes(fig);
metricValues = max(tableData.(metricName), 1e-6);
boxplot(ax, metricValues, cellstr(tableData.CaseLabel), 'Symbol', 'o', 'Colors', [0.2 0.2 0.2]);
if any(metricValues > 0)
    set(ax, 'YScale', 'log');
end
grid(ax, 'on');
xlabel(ax, '系统版本', 'FontName', ctx.fontName, 'FontWeight', 'bold');
ylabel(ax, metricName, 'FontName', ctx.fontName, 'FontWeight', 'bold');
title(ax, titleText, 'FontName', ctx.fontName, 'FontWeight', 'bold');
set(ax, 'FontName', ctx.fontName, 'FontSize', 11, 'LineWidth', 1.0);

suite_add_caption(fig, noteText, ctx);
suite_export_figure(fig, fullfile(ctx.figureDir, fileName));
suite_append_figure_note(ctx, fileName, noteText);
close(fig);
end

function suite_plot_nmse_errorbar(ctx, summaryTable, titleText, fileName, noteText)
fig = suite_default_figure(ctx);
ax = axes(fig);
meanVals = max(summaryTable.NMSE_Mean, 1e-6);
lowerErr = min(summaryTable.NMSE_Std, max(meanVals - 1e-6, 0));
upperErr = summaryTable.NMSE_Std;
errorbar(ax, 1:height(summaryTable), meanVals, lowerErr, upperErr, '-o', ...
    'LineWidth', 1.8, 'MarkerSize', 7, 'Color', [0.85 0.33 0.10], ...
    'MarkerFaceColor', [0.85 0.33 0.10]);
set(ax, 'YScale', 'log');
grid(ax, 'on');
xticks(ax, 1:height(summaryTable));
xticklabels(ax, cellstr(summaryTable.CaseLabel));
xlabel(ax, '系统版本', 'FontName', ctx.fontName, 'FontWeight', 'bold');
ylabel(ax, 'NMSE', 'FontName', ctx.fontName, 'FontWeight', 'bold');
title(ax, titleText, 'FontName', ctx.fontName, 'FontWeight', 'bold');
set(ax, 'FontName', ctx.fontName, 'FontSize', 11, 'LineWidth', 1.0);

suite_add_caption(fig, noteText, ctx);
suite_export_figure(fig, fullfile(ctx.figureDir, fileName));
suite_append_figure_note(ctx, fileName, noteText);
close(fig);
end

function labels = suite_case_labels(cases)
labels = cell(1, numel(cases));
for i = 1:numel(cases)
    labels{i} = cases(i).label;
end
end

function fig = suite_default_figure(ctx)
fig = figure('Visible', 'off', 'Color', 'w', 'Position', ctx.plotSize);
end

function suite_add_caption(fig, noteText, ctx)
annotation(fig, 'textbox', [0.08 0.01 0.84 0.08], ...
    'String', noteText, ...
    'FitBoxToText', 'off', ...
    'EdgeColor', 'none', ...
    'Interpreter', 'none', ...
    'FontName', ctx.fontName, ...
    'FontSize', 10, ...
    'Color', [0.2 0.2 0.2]);
end

function suite_export_figure(fig, filePath)
if exist('exportgraphics', 'file') == 2
    exportgraphics(fig, filePath, 'Resolution', 300);
else
    saveas(fig, filePath);
end
end

function suite_append_figure_note(ctx, fileName, noteText)
fid = fopen(ctx.figureNotePath, 'a');
if fid < 0
    return;
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>
fprintf(fid, '## %s\n\n', fileName);
fprintf(fid, '- 文件：`%s`\n', fullfile(ctx.figureDir, fileName));
fprintf(fid, '- 说明：%s\n\n', noteText);
end

function color = suite_stage_color(idx)
palette = [
    0.94 0.86 0.72
    0.88 0.78 0.60
    0.77 0.86 0.72
    0.63 0.80 0.88
    0.95 0.70 0.55
];
color = palette(idx, :);
end

function scores = suite_normalize_better_low(values)
values = values(:);
values(~isfinite(values) | values <= 0) = 1e-6;
logValues = -log10(values);
scores = suite_normalize_better_high(logValues);
end

function scores = suite_normalize_better_high(values)
values = values(:);
if all(~isfinite(values))
    scores = 0.5 * ones(size(values));
    return;
end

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

function factor = suite_capability_csi_factor(stageNames)
factor = zeros(numel(stageNames), 1);
for i = 1:numel(stageNames)
    stageName = char(stageNames(i));
    if contains(stageName, '最终增强版')
        factor(i) = 1.0;
    elseif contains(stageName, '完整接收链')
        factor(i) = 0.75;
    else
        factor(i) = 0.40;
    end
end
end

function factor = suite_capability_robust_factor(stageNames)
factor = zeros(numel(stageNames), 1);
for i = 1:numel(stageNames)
    stageName = char(stageNames(i));
    if contains(stageName, '最终增强版')
        factor(i) = 1.0;
    elseif contains(stageName, '完整接收链')
        factor(i) = 0.72;
    else
        factor(i) = 0.35;
    end
end
end

function fontName = suite_pick_font()
candidates = {'Microsoft YaHei UI', 'Microsoft YaHei', 'SimHei', 'SimSun', 'Arial Unicode MS'};
installed = listfonts;
fontName = 'Times New Roman';
for i = 1:numel(candidates)
    if any(strcmpi(installed, candidates{i}))
        fontName = candidates{i};
        return;
    end
end
end

function suite_write_summary_report(ctx, outputs)
fid = fopen(ctx.summaryPath, 'w');
if fid < 0
    return;
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '# 实验套件说明\n\n');
fprintf(fid, '- 模式：`%s`\n', ctx.mode);
fprintf(fid, '- 结果目录：`%s`\n', ctx.resultRoot);
fprintf(fid, '- 生成时间：`%s`\n', datestr(now, 31));
fprintf(fid, '- 5G LDPC 工具箱可用：`%d`\n', ctx.toolboxes.ldpc5g);
fprintf(fid, '- 5G TDL 信道工具箱可用：`%d`\n\n', ctx.toolboxes.channel5g);

fprintf(fid, '## 运行入口\n\n');
fprintf(fid, '- `run_experiment_suite(''%s'')`\n', ctx.mode);
fprintf(fid, '- `run_experiment_group(''coding'', ''%s'')`\n', ctx.mode);
fprintf(fid, '- `plot_experiment_group(''coding'', ''%s'')`\n\n', ctx.resultRoot);

fprintf(fid, '## 已生成的实验组\n\n');
groupNames = fieldnames(outputs);
for i = 1:numel(groupNames)
    fprintf(fid, '- `%s`\n', groupNames{i});
end
fprintf(fid, '\n');

fprintf(fid, '## 关键说明\n\n');
fprintf(fid, '- 图表中的标题、坐标轴和图例统一采用中文，只有 BER、BLER、NMSE、SNR 等标准缩写保留英文。\n');
fprintf(fid, '- 若本机缺少 5G Toolbox，NR-LDPC 会退化为卷积码代理链路，TDL-C 会退化为静态多径信道，但实验入口和图表脚本仍可正常运行。\n');
fprintf(fid, '- `figure_notes.md` 中记录了每张图的用途说明，便于直接写入课程报告或答辩说明。\n');
end
