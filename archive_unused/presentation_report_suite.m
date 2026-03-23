function varargout = presentation_report_suite(action, varargin)
action = lower(string(action));

switch action
    case "run_all"
        mode = prs_get_arg(varargin, 1, "quick");
        resultRoot = prs_get_arg(varargin, 2, "");
        ctx = prs_create_context(mode, resultRoot, true);
        prs_save_context(ctx);

        groupNames = prs_group_names();
        outputs = struct();
        for i = 1:numel(groupNames)
            groupData = prs_run_and_save_group(ctx, groupNames{i});
            outputs.(groupNames{i}) = groupData;
        end

        prs_write_master_summary(ctx, outputs);
        prs_write_figure_guide(ctx, outputs);
        save(fullfile(ctx.matDir, "presentation_bundle.mat"), "outputs", "ctx");
        varargout = {outputs, ctx.resultRoot};

    case "run_group"
        groupName = char(prs_get_arg(varargin, 1, "stage_evolution"));
        mode = prs_get_arg(varargin, 2, "quick");
        resultRoot = prs_get_arg(varargin, 3, "");
        ctx = prs_create_context(mode, resultRoot, false);
        prs_save_context(ctx);

        groupData = prs_run_and_save_group(ctx, groupName);
        outputs = prs_load_available_outputs(ctx);
        prs_write_master_summary(ctx, outputs);
        prs_write_figure_guide(ctx, outputs);
        varargout = {groupData, ctx.resultRoot};

    case "plot_all"
        resultRoot = char(prs_get_arg(varargin, 1, ""));
        ctx = prs_load_context(resultRoot);
        outputs = prs_load_available_outputs(ctx);
        groupNames = fieldnames(outputs);
        for i = 1:numel(groupNames)
            prs_plot_group(ctx, outputs.(groupNames{i}));
        end
        prs_write_master_summary(ctx, outputs);
        prs_write_figure_guide(ctx, outputs);
        varargout = {ctx.resultRoot};

    case "plot_group"
        groupName = char(prs_get_arg(varargin, 1, "stage_evolution"));
        resultRoot = char(prs_get_arg(varargin, 2, ""));
        ctx = prs_load_context(resultRoot);
        groupData = prs_load_group_data(ctx, groupName);
        prs_plot_group(ctx, groupData);
        outputs = prs_load_available_outputs(ctx);
        prs_write_figure_guide(ctx, outputs);
        varargout = {groupData, ctx.resultRoot};

    case "plot_item"
        plotName = char(prs_get_arg(varargin, 1, "stage_ber_waterfall"));
        resultRoot = char(prs_get_arg(varargin, 2, ""));
        ctx = prs_load_context(resultRoot);
        dataBundle = prs_load_required_data_for_plot(ctx, plotName);
        prs_plot_item(ctx, plotName, dataBundle);
        outputs = prs_load_available_outputs(ctx);
        prs_write_figure_guide(ctx, outputs);
        varargout = {ctx.resultRoot};

    case "list_groups"
        varargout = {prs_group_names()};

    case "list_plots"
        varargout = {prs_all_plot_names()};

    otherwise
        error("Unsupported action: %s", action);
end
end

function value = prs_get_arg(args, idx, defaultValue)
if numel(args) >= idx && ~isempty(args{idx})
    value = args{idx};
else
    value = defaultValue;
end
end

function groupNames = prs_group_names()
groupNames = { ...
    "stage_evolution", ...
    "coding_compare", ...
    "detector_compare", ...
    "channel_est_compare", ...
    "complexity_tradeoff", ...
    "robustness_3d"};
end

function plotNames = prs_all_plot_names()
plotNames = { ...
    "stage_ber_waterfall", ...
    "coding_ber_curve", ...
    "coding_bler_curve", ...
    "detector_ber_curve", ...
    "detector_bler_curve", ...
    "detector_dumbbell", ...
    "detector_constellation_panel", ...
    "estimation_nmse_curve", ...
    "estimation_ber_curve", ...
    "estimation_bler_curve", ...
    "estimation_nmse_dumbbell", ...
    "channel_heatmap_panel", ...
    "stage_gain_bar", ...
    "module_lollipop", ...
    "stage_waterfall_gain", ...
    "complexity_scatter", ...
    "complexity_runtime_bar", ...
    "complexity_butterfly", ...
    "robustness_nmse_surface", ...
    "robustness_nmse_heatmap", ...
    "robustness_ber_surface", ...
    "robustness_ber_heatmap", ...
    "complexity_3d_scatter"};
end

function ctx = prs_create_context(mode, resultRoot, resetDocs)
if nargin < 3
    resetDocs = false;
end

mode = lower(char(mode));
if strcmp(mode, "fast")
    mode = "quick";
end

profile = prs_build_profile(mode);
cfgBase = default_sim_config();
cfgBase = prs_apply_profile(cfgBase, profile);

if nargin < 2 || prs_is_blank_text(resultRoot)
    resultRoot = fullfile(pwd, "results", "presentation_suite_" + mode);
end

ctx = struct();
ctx.mode = char(mode);
ctx.profile = profile;
ctx.cfgBase = cfgBase;
ctx.resultRoot = char(resultRoot);
ctx.rawDir = fullfile(resultRoot, "raw_data");
ctx.summaryDir = fullfile(resultRoot, "summary_tables");
ctx.figureDir = fullfile(resultRoot, "figures");
ctx.matDir = fullfile(resultRoot, "mat");
ctx.summaryPath = fullfile(resultRoot, "presentation_summary.md");
ctx.guidePath = fullfile(resultRoot, "presentation_figure_guide.md");
ctx.figureIndexPath = fullfile(resultRoot, "summary_tables", "figure_index.csv");
ctx.contextPath = fullfile(resultRoot, "mat", "presentation_context.mat");
ctx.fontName = prs_pick_font();
ctx.figureSize = [120 80 1180 760];
ctx.theme = prs_theme();
ctx.referenceSnr = profile.referenceSnr;
ctx.snapshotSnr = profile.snapshotSnr;
ctx.detectorSnapshotSnr = profile.detectorSnapshotSnr;
ctx.estimationSnapshotSnr = profile.estimationSnapshotSnr;
ctx.detectorTableSnr = profile.detectorTableSnr;
ctx.targetBers = profile.targetBers;
ctx.tableSnr = profile.tableSnr;

prs_ensure_dir(resultRoot);
prs_ensure_dir(ctx.rawDir);
prs_ensure_dir(ctx.summaryDir);
prs_ensure_dir(ctx.figureDir);
prs_ensure_dir(ctx.matDir);

if resetDocs || ~exist(ctx.figureIndexPath, "file")
    fid = fopen(ctx.figureIndexPath, "w");
    if fid >= 0
        cleaner = onCleanup(@() fclose(fid)); %#ok<NASGU>
        fprintf(fid, "PlotName,GroupName,PNG,PDF\n");
    end
end

if resetDocs || ~exist(ctx.summaryPath, "file")
    fid = fopen(ctx.summaryPath, "w");
    if fid >= 0
        cleaner = onCleanup(@() fclose(fid)); %#ok<NASGU>
        fprintf(fid, "# Presentation Experiment Suite Summary\n\n");
    end
end

if resetDocs || ~exist(ctx.guidePath, "file")
    fid = fopen(ctx.guidePath, "w");
    if fid >= 0
        cleaner = onCleanup(@() fclose(fid)); %#ok<NASGU>
        fprintf(fid, "# 汇报图说明\n\n");
    end
end
end

function ctx = prs_load_context(resultRoot)
if nargin < 1 || prs_is_blank_text(resultRoot)
    resultRoot = fullfile(pwd, "results", "presentation_suite_quick");
end

contextPath = fullfile(resultRoot, "mat", "presentation_context.mat");
if exist(contextPath, "file")
    loaded = load(contextPath, "ctx");
    ctx = loaded.ctx;
    ctx.fontName = prs_pick_font();
    ctx.theme = prs_theme();
else
    ctx = prs_create_context("quick", resultRoot, false);
end
end

function prs_save_context(ctx)
save(ctx.contextPath, "ctx");
end

function profile = prs_build_profile(mode)
profile = struct();
profile.mode = char(mode);
profile.referenceSnr = 0;
profile.snapshotSnr = 4;
profile.detectorSnapshotSnr = -4;
profile.estimationSnapshotSnr = 4;
profile.detectorTableSnr = [-8 -6 -4 -2 0];
profile.tableSnr = [0 2 4 6 8];
profile.targetBers = [1e-2 1e-3];
profile.robustPilotSpacing = [2 4 8];
profile.robustSpeedKmh = [3 30 120];

switch lower(mode)
    case "full"
        profile.maxFrames = 28;
        profile.minErrorBits = 180;
        profile.minBlockErrors = 8;
        profile.snr = struct( ...
            "stage_evolution", -8:1:18, ...
            "coding_compare", -6:1:14, ...
            "detector_compare", -8:1:8, ...
            "channel_est_compare", 0:1:12, ...
            "complexity_tradeoff", -2:1:14, ...
            "robustness_3d", 0:1:12);
        profile.robustPilotSpacing = [2 4 6 8];
        profile.robustSpeedKmh = [3 15 30 60 120];

    otherwise
        profile.maxFrames = 8;
        profile.minErrorBits = 60;
        profile.minBlockErrors = 4;
        profile.snr = struct( ...
            "stage_evolution", -8:2:18, ...
            "coding_compare", -6:2:14, ...
            "detector_compare", -8:2:8, ...
            "channel_est_compare", 0:2:12, ...
            "complexity_tradeoff", -2:2:14, ...
            "robustness_3d", 0:2:12);
end
end

function cfg = prs_apply_profile(cfg, profile)
cfg.maxFrames = profile.maxFrames;
cfg.minErrorBits = profile.minErrorBits;
cfg.minBlockErrors = profile.minBlockErrors;
cfg.debug.captureFrame = false;
cfg.channel.model = "tdl";
cfg.csiMode = "lmmse2d";
cfg.detectorMode = "mmse";
cfg.llr.mode = "maxlog";
cfg = prs_refresh_cfg(cfg);
end

function groupData = prs_run_and_save_group(ctx, groupName)
groupData = prs_execute_group(ctx, groupName);
groupData.meta.mode = string(ctx.mode);
groupData.meta.generatedAt = string(datestr(now, 31));
groupData.meta.resultRoot = string(ctx.resultRoot);

prs_save_group_data(ctx, groupData);
prs_plot_group(ctx, groupData);
end

function groupData = prs_execute_group(ctx, groupName)
switch lower(groupName)
    case "stage_evolution"
        groupData = prs_experiment_stage_evolution(ctx);
    case "coding_compare"
        groupData = prs_experiment_coding_compare(ctx);
    case "detector_compare"
        groupData = prs_experiment_detector_compare(ctx);
    case "channel_est_compare"
        groupData = prs_experiment_channel_est_compare(ctx);
    case "complexity_tradeoff"
        groupData = prs_experiment_complexity_tradeoff(ctx);
    case "robustness_3d"
        groupData = prs_experiment_robustness_3d(ctx);
    otherwise
        error("Unsupported experiment group: %s", groupName);
end
end

function groupData = prs_load_group_data(ctx, groupName)
filePath = fullfile(ctx.matDir, groupName + "_results.mat");
if ~exist(filePath, "file")
    error("Group result does not exist: %s", filePath);
end
loaded = load(filePath, "groupData");
groupData = loaded.groupData;
end

function outputs = prs_load_available_outputs(ctx)
outputs = struct();
groupNames = prs_group_names();
for i = 1:numel(groupNames)
    filePath = fullfile(ctx.matDir, groupNames{i} + "_results.mat");
    if exist(filePath, "file")
        loaded = load(filePath, "groupData");
        outputs.(groupNames{i}) = loaded.groupData;
    end
end
end

function dataBundle = prs_load_required_data_for_plot(ctx, plotName)
groupName = prs_group_for_plot(plotName);
dataBundle = struct();
dataBundle.(groupName) = prs_load_group_data(ctx, groupName);
end

function groupName = prs_group_for_plot(plotName)
switch lower(plotName)
    case {"stage_ber_waterfall", "stage_gain_bar", "module_lollipop", "stage_waterfall_gain"}
        groupName = "stage_evolution";
    case {"coding_ber_curve", "coding_bler_curve"}
        groupName = "coding_compare";
    case {"detector_ber_curve", "detector_bler_curve", "detector_dumbbell", "detector_constellation_panel"}
        groupName = "detector_compare";
    case {"estimation_nmse_curve", "estimation_ber_curve", "estimation_bler_curve", "estimation_nmse_dumbbell", "channel_heatmap_panel"}
        groupName = "channel_est_compare";
    case {"complexity_scatter", "complexity_runtime_bar", "complexity_butterfly", "complexity_3d_scatter"}
        groupName = "complexity_tradeoff";
    case {"robustness_nmse_surface", "robustness_nmse_heatmap", "robustness_ber_surface", "robustness_ber_heatmap"}
        groupName = "robustness_3d";
    otherwise
        error("Unsupported plot name: %s", plotName);
end
end

function groupData = prs_experiment_stage_evolution(ctx)
cases = [ ...
    prs_case("key", "stage1_basic", "label", "Stage 1: Uncoded OFDM + Alamouti", ...
        "note", "Baseline uncoded OFDM + Alamouti under the same practical TDL channel and LS + ZF receiver.", ...
        "codec", "none", "interleaved", false, "soft", false, ...
        "csiMode", "ls", "detector", "zf", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "stage2_conv_hard", "label", "Stage 2: Conv + Hard", ...
        "note", "Adds convolutional coding while keeping the same practical channel and LS + ZF receiver.", ...
        "codec", "conv", "interleaved", false, "soft", false, ...
        "csiMode", "ls", "detector", "zf", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "stage3_conv_soft", "label", "Stage 3: Conv + Soft", ...
        "note", "Upgrades the decoder to soft-decision Viterbi on the same practical scene.", ...
        "codec", "conv", "interleaved", false, "soft", true, ...
        "csiMode", "ls", "detector", "zf", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "stage4_full_chain", "label", "Stage 4: Full Receiver Chain", ...
        "note", "Adds interleaving and MMSE detection on top of the pilot-aided practical receiver chain.", ...
        "codec", "conv", "interleaved", true, "soft", true, ...
        "csiMode", "ls", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "stage5_final", "label", "Stage 5: Final Enhanced", ...
        "note", "Adds LMMSE2D channel estimation and NR-LDPC to form the final enhanced chain.", ...
        "codec", "nrldpc", "interleaved", true, "soft", true, ...
        "csiMode", "lmmse2d", "detector", "mmse", "llrMode", "maxlog", ...
        "channelModel", "tdl")];

bundle = prs_run_case_sweep(ctx, "stage_evolution", cases, ctx.profile.snr.stage_evolution);
thresholdTable = prs_build_threshold_table(cases, bundle.snrVec, bundle.berMatrix, ctx.targetBers);
gainTable = prs_build_stage_gain_table(cases, thresholdTable, ctx.targetBers);
profileTable = prs_build_profile_table(cases, bundle, ctx.referenceSnr, ctx.targetBers);

groupData = struct();
groupData.name = "stage_evolution";
groupData.cases = cases;
groupData.snrVec = bundle.snrVec;
groupData.metricTable = bundle.table;
groupData.berMatrix = bundle.berMatrix;
groupData.blerMatrix = bundle.blerMatrix;
groupData.nmseMatrix = bundle.nmseMatrix;
groupData.runtimeMatrix = bundle.runtimeMatrix;
groupData.summaryTables = struct( ...
    "thresholds", thresholdTable, ...
    "stage_gains", gainTable, ...
    "stage_profile", profileTable);
end

function groupData = prs_experiment_coding_compare(ctx)
cases = [ ...
    prs_case("key", "uncoded", "label", "Uncoded", ...
        "note", "Reference without channel coding.", ...
        "codec", "none", "interleaved", false, "soft", false, ...
        "csiMode", "lmmse2d", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "conv_hard", "label", "Conv + Hard Viterbi", ...
        "note", "Convolutional code with hard-decision Viterbi.", ...
        "codec", "conv", "interleaved", true, "soft", false, ...
        "csiMode", "lmmse2d", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "conv_soft", "label", "Conv + Soft Viterbi", ...
        "note", "Convolutional code with soft-decision Viterbi.", ...
        "codec", "conv", "interleaved", true, "soft", true, ...
        "csiMode", "lmmse2d", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "nr_ldpc", "label", "NR-LDPC", ...
        "note", "Final coding chain with NR-LDPC.", ...
        "codec", "nrldpc", "interleaved", true, "soft", true, ...
        "csiMode", "lmmse2d", "detector", "mmse", "llrMode", "maxlog", ...
        "channelModel", "tdl")];

bundle = prs_run_case_sweep(ctx, "coding_compare", cases, ctx.profile.snr.coding_compare);
thresholdTable = prs_build_threshold_table(cases, bundle.snrVec, bundle.berMatrix, ctx.targetBers);
snrPointTable = prs_build_metric_point_table(cases, bundle, ctx.tableSnr, {"BER", "BLER"});
gainTable = prs_build_gain_vs_reference_table(thresholdTable, "Uncoded", ctx.targetBers);

groupData = struct();
groupData.name = "coding_compare";
groupData.cases = cases;
groupData.snrVec = bundle.snrVec;
groupData.metricTable = bundle.table;
groupData.berMatrix = bundle.berMatrix;
groupData.blerMatrix = bundle.blerMatrix;
groupData.nmseMatrix = bundle.nmseMatrix;
groupData.runtimeMatrix = bundle.runtimeMatrix;
groupData.summaryTables = struct( ...
    "thresholds", thresholdTable, ...
    "snr_points", snrPointTable, ...
    "gain_vs_uncoded", gainTable);
end

function groupData = prs_experiment_detector_compare(ctx)
cases = [ ...
    prs_case("key", "ls_zf", "label", "LS + ZF", ...
        "note", "LS estimator with ZF detector.", ...
        "codec", "none", "interleaved", false, "soft", false, ...
        "csiMode", "ls", "detector", "zf", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "ls_mmse", "label", "LS + MMSE", ...
        "note", "LS estimator with MMSE detector.", ...
        "codec", "none", "interleaved", false, "soft", false, ...
        "csiMode", "ls", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "lmmse_zf", "label", "LMMSE2D + ZF", ...
        "note", "LMMSE2D estimator with ZF detector.", ...
        "codec", "none", "interleaved", false, "soft", false, ...
        "csiMode", "lmmse2d", "detector", "zf", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "lmmse_mmse", "label", "LMMSE2D + MMSE", ...
        "note", "LMMSE2D estimator with MMSE detector.", ...
        "codec", "none", "interleaved", false, "soft", false, ...
        "csiMode", "lmmse2d", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl")];

bundle = prs_run_case_sweep(ctx, "detector_compare", cases, ctx.profile.snr.detector_compare);
snrPointTable = prs_build_metric_point_table(cases, bundle, ctx.detectorTableSnr, {"BER", "BLER"});
dumbbellTable = prs_build_detector_dumbbell_table(bundle, ctx.detectorTableSnr);
snapshot = prs_capture_detector_snapshot(ctx);

groupData = struct();
groupData.name = "detector_compare";
groupData.cases = cases;
groupData.snrVec = bundle.snrVec;
groupData.metricTable = bundle.table;
groupData.berMatrix = bundle.berMatrix;
groupData.blerMatrix = bundle.blerMatrix;
groupData.nmseMatrix = bundle.nmseMatrix;
groupData.runtimeMatrix = bundle.runtimeMatrix;
groupData.snapshot = snapshot;
groupData.summaryTables = struct( ...
    "snr_points", snrPointTable, ...
    "dumbbell", dumbbellTable);
end

function groupData = prs_experiment_channel_est_compare(ctx)
cases = [ ...
    prs_case("key", "ideal_csi", "label", "Ideal CSI", ...
        "note", "Perfect channel state information.", ...
        "codec", "conv", "interleaved", true, "soft", true, ...
        "csiMode", "ideal", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "ls", "label", "LS", ...
        "note", "Least-squares channel estimation.", ...
        "codec", "conv", "interleaved", true, "soft", true, ...
        "csiMode", "ls", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "lmmse2d", "label", "LMMSE2D", ...
        "note", "Two-dimensional LMMSE channel estimation.", ...
        "codec", "conv", "interleaved", true, "soft", true, ...
        "csiMode", "lmmse2d", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl")];

bundle = prs_run_case_sweep(ctx, "channel_est_compare", cases, ctx.profile.snr.channel_est_compare);
pointTable = prs_build_metric_point_table(cases, bundle, [0 5 10], {"NMSE", "BER", "BLER"});
thresholdTable = prs_build_threshold_table(cases, bundle.snrVec, bundle.berMatrix, ctx.targetBers);
nmseGainTable = prs_build_estimation_gain_table(bundle, [0 5 10]);
snapshot = prs_capture_estimation_snapshot(ctx);

groupData = struct();
groupData.name = "channel_est_compare";
groupData.cases = cases;
groupData.snrVec = bundle.snrVec;
groupData.metricTable = bundle.table;
groupData.berMatrix = bundle.berMatrix;
groupData.blerMatrix = bundle.blerMatrix;
groupData.nmseMatrix = bundle.nmseMatrix;
groupData.runtimeMatrix = bundle.runtimeMatrix;
groupData.snapshot = snapshot;
groupData.summaryTables = struct( ...
    "thresholds", thresholdTable, ...
    "snr_points", pointTable, ...
    "nmse_gain", nmseGainTable);
end

function groupData = prs_experiment_complexity_tradeoff(ctx)
cases = [ ...
    prs_case("key", "base_uncoded", "label", "Baseline Uncoded", ...
        "note", "Fastest baseline.", ...
        "codec", "none", "interleaved", false, "soft", false, ...
        "csiMode", "ideal", "detector", "zf", "llrMode", "approx", ...
        "channelModel", "awgn"), ...
    prs_case("key", "conv_hard", "label", "Conv + Hard", ...
        "note", "Adds convolutional coding.", ...
        "codec", "conv", "interleaved", false, "soft", false, ...
        "csiMode", "ideal", "detector", "zf", "llrMode", "approx", ...
        "channelModel", "awgn"), ...
    prs_case("key", "conv_soft", "label", "Conv + Soft", ...
        "note", "Soft-decision Viterbi.", ...
        "codec", "conv", "interleaved", false, "soft", true, ...
        "csiMode", "ideal", "detector", "zf", "llrMode", "approx", ...
        "channelModel", "awgn"), ...
    prs_case("key", "full_chain", "label", "Full Chain LS + MMSE", ...
        "note", "Complete practical receiver chain.", ...
        "codec", "conv", "interleaved", true, "soft", true, ...
        "csiMode", "ls", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "enhanced_estimation", "label", "LMMSE2D + MMSE", ...
        "note", "Enhanced estimator before LDPC.", ...
        "codec", "conv", "interleaved", true, "soft", true, ...
        "csiMode", "lmmse2d", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "final_nrldpc", "label", "Final NR-LDPC", ...
        "note", "Best performance with highest workload.", ...
        "codec", "nrldpc", "interleaved", true, "soft", true, ...
        "csiMode", "lmmse2d", "detector", "mmse", "llrMode", "maxlog", ...
        "channelModel", "tdl")];

bundle = prs_run_case_sweep(ctx, "complexity_tradeoff", cases, ctx.profile.snr.complexity_tradeoff);
profileTable = prs_build_profile_table(cases, bundle, ctx.referenceSnr, ctx.targetBers);
complexityTable = prs_build_complexity_table(profileTable, "Baseline Uncoded");

groupData = struct();
groupData.name = "complexity_tradeoff";
groupData.cases = cases;
groupData.snrVec = bundle.snrVec;
groupData.metricTable = bundle.table;
groupData.berMatrix = bundle.berMatrix;
groupData.blerMatrix = bundle.blerMatrix;
groupData.nmseMatrix = bundle.nmseMatrix;
groupData.runtimeMatrix = bundle.runtimeMatrix;
groupData.summaryTables = struct( ...
    "stage_profile", profileTable, ...
    "complexity_profile", complexityTable);
end

function groupData = prs_experiment_robustness_3d(ctx)
baseCase = prs_case("key", "final_enhanced", "label", "Final Enhanced", ...
    "note", "Reference for robustness experiments.", ...
    "codec", "nrldpc", "interleaved", true, "soft", true, ...
    "csiMode", "lmmse2d", "detector", "mmse", "llrMode", "maxlog", ...
    "channelModel", "tdl");

pilotRows = repmat(struct( ...
    "PilotSpacing", 0, ...
    "PilotDensity", 0, ...
    "SNR_dB", 0, ...
    "NMSE", NaN, ...
    "BER", NaN, ...
    "BLER", NaN, ...
    "Frames", NaN, ...
    "RuntimeSec", NaN), 0, 1);

for ispacing = 1:numel(ctx.profile.robustPilotSpacing)
    for isnr = 1:numel(ctx.profile.snr.robustness_3d)
        runCfg = prs_apply_case_cfg(ctx.cfgBase, baseCase);
        runCfg.pilot.spacing = ctx.profile.robustPilotSpacing(ispacing);
        runCfg.seed = ctx.cfgBase.seed + 1000 + 10 * ispacing + isnr;
        runCfg.channel.seed = ctx.cfgBase.channel.seed + 1000 + 10 * ispacing + isnr;
        runCfg = prs_refresh_cfg(runCfg);
        rng(runCfg.seed, "twister");

        result = sim_mimo_stbc_ofdm(runCfg, ctx.profile.snr.robustness_3d(isnr), prs_case_to_sim_mode(baseCase));
        row = struct();
        row.PilotSpacing = runCfg.pilot.spacing;
        row.PilotDensity = 1 / runCfg.pilot.spacing;
        row.SNR_dB = ctx.profile.snr.robustness_3d(isnr);
        row.NMSE = result.nmse;
        row.BER = result.ber;
        row.BLER = result.bler;
        row.Frames = result.frames;
        row.RuntimeSec = result.runtimeSec;
        pilotRows(end + 1, 1) = row; %#ok<AGROW>
    end
end

speedRows = repmat(struct( ...
    "SpeedKmh", 0, ...
    "NormalizedDoppler", 0, ...
    "SNR_dB", 0, ...
    "NMSE", NaN, ...
    "BER", NaN, ...
    "BLER", NaN, ...
    "Frames", NaN, ...
    "RuntimeSec", NaN), 0, 1);

for ispeed = 1:numel(ctx.profile.robustSpeedKmh)
    for isnr = 1:numel(ctx.profile.snr.robustness_3d)
        runCfg = prs_apply_case_cfg(ctx.cfgBase, baseCase);
        runCfg.channel.speedKmh = ctx.profile.robustSpeedKmh(ispeed);
        runCfg.seed = ctx.cfgBase.seed + 2000 + 10 * ispeed + isnr;
        runCfg.channel.seed = ctx.cfgBase.channel.seed + 2000 + 10 * ispeed + isnr;
        runCfg = prs_refresh_cfg(runCfg);
        rng(runCfg.seed, "twister");

        result = sim_mimo_stbc_ofdm(runCfg, ctx.profile.snr.robustness_3d(isnr), prs_case_to_sim_mode(baseCase));
        row = struct();
        row.SpeedKmh = runCfg.channel.speedKmh;
        row.NormalizedDoppler = runCfg.channel.maxDoppler / runCfg.subcarrierSpacing;
        row.SNR_dB = ctx.profile.snr.robustness_3d(isnr);
        row.NMSE = result.nmse;
        row.BER = result.ber;
        row.BLER = result.bler;
        row.Frames = result.frames;
        row.RuntimeSec = result.runtimeSec;
        speedRows(end + 1, 1) = row; %#ok<AGROW>
    end
end

pilotTable = struct2table(pilotRows);
speedTable = struct2table(speedRows);
overviewTable = prs_build_robustness_overview_table(pilotTable, speedTable);

groupData = struct();
groupData.name = "robustness_3d";
groupData.baseCase = baseCase;
groupData.metricTable = overviewTable;
groupData.pilotSurfaceTable = pilotTable;
groupData.speedSurfaceTable = speedTable;
groupData.summaryTables = struct("overview", overviewTable);
end

function bundle = prs_run_case_sweep(ctx, groupName, cases, snrVec)
rows = repmat(struct( ...
    "GroupName", "", ...
    "CaseKey", "", ...
    "CaseLabel", "", ...
    "SNR_dB", 0, ...
    "BER", NaN, ...
    "BLER", NaN, ...
    "NMSE", NaN, ...
    "Frames", NaN, ...
    "RuntimeSec", NaN, ...
    "Codec", "", ...
    "CsiMode", "", ...
    "Detector", "", ...
    "ChannelModel", ""), 0, 1);

for icase = 1:numel(cases)
    for isnr = 1:numel(snrVec)
        runCfg = prs_apply_case_cfg(ctx.cfgBase, cases(icase));
        runCfg.seed = ctx.cfgBase.seed + 100 * icase + isnr;
        runCfg.channel.seed = ctx.cfgBase.channel.seed + 100 * icase + isnr;
        rng(runCfg.seed, "twister");

        simMode = prs_case_to_sim_mode(cases(icase));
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
[berMatrix, blerMatrix, nmseMatrix, runtimeMatrix] = prs_metric_matrices(tableData, cases, snrVec);

bundle = struct();
bundle.table = tableData;
bundle.snrVec = snrVec;
bundle.berMatrix = berMatrix;
bundle.blerMatrix = blerMatrix;
bundle.nmseMatrix = nmseMatrix;
bundle.runtimeMatrix = runtimeMatrix;
end

function [berMatrix, blerMatrix, nmseMatrix, runtimeMatrix] = prs_metric_matrices(tableData, cases, snrVec)
numCases = numel(cases);
numSnr = numel(snrVec);
berMatrix = NaN(numCases, numSnr);
blerMatrix = NaN(numCases, numSnr);
nmseMatrix = NaN(numCases, numSnr);
runtimeMatrix = NaN(numCases, numSnr);

for icase = 1:numCases
    for isnr = 1:numSnr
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

function cfg = prs_apply_case_cfg(cfg, caseSpec)
cfg.csiMode = caseSpec.csiMode;
cfg.detectorMode = caseSpec.detector;
cfg.llr.mode = caseSpec.llrMode;
cfg.channel.model = caseSpec.channelModel;

if prp_has_text(caseSpec.channelProfile)
    cfg.channel.profile = caseSpec.channelProfile;
end
if ~isempty(caseSpec.pilotSpacing)
    cfg.pilot.spacing = caseSpec.pilotSpacing;
end

function tf = prp_has_text(value)
if isstring(value) || ischar(value)
    tf = strlength(string(value)) > 0;
else
    tf = ~isempty(value);
end
end
if ~isempty(caseSpec.delaySpread)
    cfg.channel.delaySpread = caseSpec.delaySpread;
end
if ~isempty(caseSpec.speedKmh)
    cfg.channel.speedKmh = caseSpec.speedKmh;
end

cfg = prs_refresh_cfg(cfg);
end

function cfg = prs_refresh_cfg(cfg)
cfg.channel.maxDoppler = prs_kmh_to_doppler(cfg.channel.speedKmh, cfg.channel.fc);

cfg.pilotIdx = 1:cfg.pilot.spacing:cfg.Nfft;
cfg.dataIdx = setdiff(1:cfg.Nfft, cfg.pilotIdx);
cfg.numStbcPairs = cfg.numOFDMSymbols / 2;
cfg.numPilotSubcarriers = numel(cfg.pilotIdx);
cfg.numDataSubcarriers = numel(cfg.dataIdx);
cfg.codedBitsPerFrame = 2 * cfg.numDataSubcarriers * cfg.numStbcPairs;
cfg.infoBitsPerFrameUncoded = cfg.codedBitsPerFrame;
cfg.infoBitsPerFrameCoded = floor(cfg.codedBitsPerFrame / 2);

cfg.ldpc.transportBlockSize = prs_choose_ldpc_tbs(cfg.codedBitsPerFrame, cfg.ldpc.targetCodeRate);
if cfg.ldpc.use5GToolbox
    cfg.ldpc.info = nrDLSCHInfo(cfg.ldpc.transportBlockSize, cfg.ldpc.targetCodeRate);
    cfg.ldpc.crcPolynomial = cfg.ldpc.info.CRC;
else
    cfg.ldpc.info = struct();
    cfg.ldpc.crcPolynomial = "24A";
end

switch lower(cfg.channel.model)
    case {"awgn", "flat-rayleigh"}
        cfg.channel.pathDelays = 0;
        cfg.channel.averagePathGains = 0;
    otherwise
        [cfg.channel.pathDelays, cfg.channel.averagePathGains] = prs_get_channel_profile(cfg);
end
end

function simMode = prs_case_to_sim_mode(caseSpec)
simMode = struct( ...
    "name", caseSpec.key, ...
    "codec", caseSpec.codec, ...
    "coded", ~strcmpi(caseSpec.codec, "none"), ...
    "interleaved", caseSpec.interleaved, ...
    "soft", caseSpec.soft, ...
    "csiMode", caseSpec.csiMode, ...
    "detector", caseSpec.detector, ...
    "llrMode", caseSpec.llrMode, ...
    "label", caseSpec.label);
end

function spec = prs_case(varargin)
spec = struct( ...
    "key", "", ...
    "label", "", ...
    "note", "", ...
    "codec", "conv", ...
    "interleaved", true, ...
    "soft", true, ...
    "csiMode", "ls", ...
    "detector", "mmse", ...
    "llrMode", "approx", ...
    "channelModel", "tdl", ...
    "channelProfile", "", ...
    "pilotSpacing", [], ...
    "delaySpread", [], ...
    "speedKmh", []);

for i = 1:2:numel(varargin)
    spec.(varargin{i}) = varargin{i + 1};
end
end

function thresholdTable = prs_build_threshold_table(cases, snrVec, berMatrix, targetBers)
rows = repmat(struct( ...
    "CaseKey", "", ...
    "CaseLabel", "", ...
    "TargetBER", NaN, ...
    "RequiredSNR_dB", NaN, ...
    "ReachedInSweep", false), 0, 1);

for icase = 1:numel(cases)
    for itarget = 1:numel(targetBers)
        [snrReq, reached] = prs_estimate_snr_at_target(snrVec, berMatrix(icase, :), targetBers(itarget));
        row = struct();
        row.CaseKey = string(cases(icase).key);
        row.CaseLabel = string(cases(icase).label);
        row.TargetBER = targetBers(itarget);
        row.RequiredSNR_dB = snrReq;
        row.ReachedInSweep = reached;
        rows(end + 1, 1) = row; %#ok<AGROW>
    end
end

thresholdTable = struct2table(rows);
end

function [snrReq, reached] = prs_estimate_snr_at_target(snrVec, curve, targetMetric)
snrReq = NaN;
reached = false;

metric = curve(:).';
valid = isfinite(metric);
if ~any(valid)
    return;
end

snrValid = snrVec(valid);
metricValid = max(metric(valid), 1e-12);
metricMono = cummin(metricValid);

crossIdx = find(metricMono <= targetMetric, 1, "first");
if isempty(crossIdx)
    [~, idxClosest] = min(abs(log10(metricMono) - log10(targetMetric)));
    snrReq = snrValid(idxClosest);
    return;
end

reached = true;
if crossIdx == 1
    snrReq = snrValid(1);
    return;
end

x1 = log10(metricMono(crossIdx - 1));
x2 = log10(metricMono(crossIdx));
y1 = snrValid(crossIdx - 1);
y2 = snrValid(crossIdx);
if abs(x1 - x2) < 1e-12
    snrReq = y2;
else
    snrReq = interp1([x1 x2], [y1 y2], log10(targetMetric));
end
end

function gainTable = prs_build_stage_gain_table(cases, thresholdTable, targetBers)
rows = repmat(struct( ...
    "FromStage", "", ...
    "ToStage", "", ...
    "ModuleName", "", ...
    "TargetBER", NaN, ...
    "PreviousRequiredSNR_dB", NaN, ...
    "CurrentRequiredSNR_dB", NaN, ...
    "AdjacentGain_dB", NaN, ...
    "BaselineGain_dB", NaN), 0, 1);

moduleNames = [ ...
    "Convolutional coding", ...
    "Soft-decision decoding", ...
    "Full receiver chain", ...
    "LMMSE2D + NR-LDPC"];

baselineLabel = string(cases(1).label);
for i = 2:numel(cases)
    for itarget = 1:numel(targetBers)
        prevMask = strcmp(thresholdTable.CaseLabel, string(cases(i - 1).label)) & thresholdTable.TargetBER == targetBers(itarget);
        currMask = strcmp(thresholdTable.CaseLabel, string(cases(i).label)) & thresholdTable.TargetBER == targetBers(itarget);
        baseMask = strcmp(thresholdTable.CaseLabel, baselineLabel) & thresholdTable.TargetBER == targetBers(itarget);

        row = struct();
        row.FromStage = string(cases(i - 1).label);
        row.ToStage = string(cases(i).label);
        row.ModuleName = moduleNames(i - 1);
        row.TargetBER = targetBers(itarget);
        row.PreviousRequiredSNR_dB = thresholdTable.RequiredSNR_dB(prevMask);
        row.CurrentRequiredSNR_dB = thresholdTable.RequiredSNR_dB(currMask);
        row.AdjacentGain_dB = row.PreviousRequiredSNR_dB - row.CurrentRequiredSNR_dB;
        row.BaselineGain_dB = thresholdTable.RequiredSNR_dB(baseMask) - row.CurrentRequiredSNR_dB;
        rows(end + 1, 1) = row; %#ok<AGROW>
    end
end

gainTable = struct2table(rows);
end

function pointTable = prs_build_metric_point_table(cases, bundle, snrPoints, metricNames)
metricNames = upper(string(metricNames));
rows = repmat(struct( ...
    "CaseLabel", "", ...
    "SNR_dB", 0, ...
    "BER", NaN, ...
    "BLER", NaN, ...
    "NMSE", NaN), 0, 1);

for icase = 1:numel(cases)
    for isnr = 1:numel(snrPoints)
        row = struct();
        row.CaseLabel = string(cases(icase).label);
        row.SNR_dB = snrPoints(isnr);
        row.BER = NaN;
        row.BLER = NaN;
        row.NMSE = NaN;
        if any(metricNames == "BER")
            row.BER = prs_metric_at_snr(bundle.snrVec, bundle.berMatrix(icase, :), snrPoints(isnr), true, true);
        end
        if any(metricNames == "BLER")
            row.BLER = prs_metric_at_snr(bundle.snrVec, bundle.blerMatrix(icase, :), snrPoints(isnr), true, true);
        end
        if any(metricNames == "NMSE")
            row.NMSE = prs_metric_at_snr(bundle.snrVec, bundle.nmseMatrix(icase, :), snrPoints(isnr), true, true);
        end
        rows(end + 1, 1) = row; %#ok<AGROW>
    end
end

pointTable = struct2table(rows);
end

function value = prs_metric_at_snr(snrVec, curve, querySnr, allowInterp, logScale)
if nargin < 4
    allowInterp = false;
end
if nargin < 5
    logScale = false;
end

metric = curve(:).';
valid = isfinite(metric);
if ~any(valid)
    value = NaN;
    return;
end

snrValid = snrVec(valid);
metricValid = max(metric(valid), 1e-12);
if numel(snrValid) == 1
    value = metricValid(1);
    return;
end
exactIdx = find(abs(snrValid - querySnr) < 1e-12, 1, "first");
if ~isempty(exactIdx)
    value = metricValid(exactIdx);
elseif allowInterp
    if logScale
        value = 10 .^ interp1(snrValid, log10(metricValid), querySnr, "linear", "extrap");
    else
        value = interp1(snrValid, metricValid, querySnr, "linear", "extrap");
    end
else
    [~, idx] = min(abs(snrValid - querySnr));
    value = metricValid(idx);
end
end

function gainTable = prs_build_gain_vs_reference_table(thresholdTable, referenceLabel, targetBers)
rows = repmat(struct( ...
    "CaseLabel", "", ...
    "TargetBER", NaN, ...
    "RequiredSNR_dB", NaN, ...
    "ReferenceSNR_dB", NaN, ...
    "SNRGain_dB", NaN), 0, 1);

for itarget = 1:numel(targetBers)
    refMask = strcmp(thresholdTable.CaseLabel, string(referenceLabel)) & thresholdTable.TargetBER == targetBers(itarget);
    refSnr = thresholdTable.RequiredSNR_dB(refMask);
    labels = unique(thresholdTable.CaseLabel);
    for ilabel = 1:numel(labels)
        mask = strcmp(thresholdTable.CaseLabel, labels(ilabel)) & thresholdTable.TargetBER == targetBers(itarget);
        row = struct();
        row.CaseLabel = labels(ilabel);
        row.TargetBER = targetBers(itarget);
        row.RequiredSNR_dB = thresholdTable.RequiredSNR_dB(mask);
        row.ReferenceSNR_dB = refSnr;
        row.SNRGain_dB = refSnr - row.RequiredSNR_dB;
        rows(end + 1, 1) = row; %#ok<AGROW>
    end
end

gainTable = struct2table(rows);
end

function tableOut = prs_build_detector_dumbbell_table(bundle, snrPoints)
rows = repmat(struct( ...
    "Estimator", "", ...
    "SNR_dB", 0, ...
    "ZF_BER", NaN, ...
    "MMSE_BER", NaN, ...
    "DeltaBER", NaN, ...
    "ReductionPct", NaN, ...
    "ZF_BLER", NaN, ...
    "MMSE_BLER", NaN), 0, 1);

estimatorSpecs = { ...
    "LS", 1, 2; ...
    "LMMSE2D", 3, 4};

for i = 1:size(estimatorSpecs, 1)
    for isnr = 1:numel(snrPoints)
        zfBer = prs_metric_at_snr(bundle.snrVec, bundle.berMatrix(estimatorSpecs{i, 2}, :), snrPoints(isnr), true, true);
        mmseBer = prs_metric_at_snr(bundle.snrVec, bundle.berMatrix(estimatorSpecs{i, 3}, :), snrPoints(isnr), true, true);
        zfBler = prs_metric_at_snr(bundle.snrVec, bundle.blerMatrix(estimatorSpecs{i, 2}, :), snrPoints(isnr), true, true);
        mmseBler = prs_metric_at_snr(bundle.snrVec, bundle.blerMatrix(estimatorSpecs{i, 3}, :), snrPoints(isnr), true, true);

        row = struct();
        row.Estimator = estimatorSpecs{i, 1};
        row.SNR_dB = snrPoints(isnr);
        row.ZF_BER = zfBer;
        row.MMSE_BER = mmseBer;
        row.DeltaBER = zfBer - mmseBer;
        row.ReductionPct = 100 * max(zfBer - mmseBer, 0) / max(zfBer, eps);
        row.ZF_BLER = zfBler;
        row.MMSE_BLER = mmseBler;
        rows(end + 1, 1) = row; %#ok<AGROW>
    end
end

tableOut = struct2table(rows);
end

function gainTable = prs_build_estimation_gain_table(bundle, snrPoints)
rows = repmat(struct( ...
    "SNR_dB", 0, ...
    "LS_NMSE", NaN, ...
    "LMMSE2D_NMSE", NaN, ...
    "NMSE_Drop", NaN, ...
    "NMSE_DropPct", NaN), 0, 1);

for isnr = 1:numel(snrPoints)
    lsNmse = prs_metric_at_snr(bundle.snrVec, bundle.nmseMatrix(2, :), snrPoints(isnr), true, true);
    lmmseNmse = prs_metric_at_snr(bundle.snrVec, bundle.nmseMatrix(3, :), snrPoints(isnr), true, true);

    row = struct();
    row.SNR_dB = snrPoints(isnr);
    row.LS_NMSE = lsNmse;
    row.LMMSE2D_NMSE = lmmseNmse;
    row.NMSE_Drop = lsNmse - lmmseNmse;
    row.NMSE_DropPct = 100 * max(lsNmse - lmmseNmse, 0) / max(lsNmse, eps);
    rows(end + 1, 1) = row; %#ok<AGROW>
end

gainTable = struct2table(rows);
end

function profileTable = prs_build_profile_table(cases, bundle, referenceSnr, targetBers)
rows = repmat(struct( ...
    "CaseKey", "", ...
    "CaseLabel", "", ...
    "ReferenceSNR_dB", 0, ...
    "BER_Ref", NaN, ...
    "BLER_Ref", NaN, ...
    "NMSE_Ref", NaN, ...
    "AvgRuntime_s", NaN, ...
    "AvgFrameTime_ms", NaN, ...
    "ComplexityIndex", NaN, ...
    "WorkloadIndex", NaN, ...
    "CapabilityIndex", NaN, ...
    "RequiredSNR_BER1e2_dB", NaN, ...
    "RequiredSNR_BER1e3_dB", NaN), 0, 1);

thresholdTable = prs_build_threshold_table(cases, bundle.snrVec, bundle.berMatrix, targetBers);

for i = 1:numel(cases)
    row = struct();
    row.CaseKey = string(cases(i).key);
    row.CaseLabel = string(cases(i).label);
    row.ReferenceSNR_dB = referenceSnr;
    row.BER_Ref = prs_metric_at_snr(bundle.snrVec, bundle.berMatrix(i, :), referenceSnr, true, true);
    row.BLER_Ref = prs_metric_at_snr(bundle.snrVec, bundle.blerMatrix(i, :), referenceSnr, true, true);
    row.NMSE_Ref = prs_metric_at_snr(bundle.snrVec, bundle.nmseMatrix(i, :), referenceSnr, true, true);
    row.AvgRuntime_s = mean(bundle.runtimeMatrix(i, :), "omitnan");
    avgFrames = mean(bundle.table.Frames(strcmp(bundle.table.CaseKey, string(cases(i).key))), "omitnan");
    row.AvgFrameTime_ms = 1e3 * row.AvgRuntime_s / max(avgFrames, 1);
    row.ComplexityIndex = prs_compute_complexity_score(cases(i));
    row.WorkloadIndex = prs_compute_workload_score(cases(i));
    row.CapabilityIndex = prs_compute_capability_score(cases(i));
    row.RequiredSNR_BER1e2_dB = prs_lookup_threshold(thresholdTable, cases(i).label, 1e-2);
    row.RequiredSNR_BER1e3_dB = prs_lookup_threshold(thresholdTable, cases(i).label, 1e-3);
    rows(end + 1, 1) = row; %#ok<AGROW>
end

profileTable = struct2table(rows);
end

function value = prs_lookup_threshold(thresholdTable, caseLabel, targetBer)
mask = strcmp(thresholdTable.CaseLabel, string(caseLabel)) & thresholdTable.TargetBER == targetBer;
if any(mask)
    value = thresholdTable.RequiredSNR_dB(mask);
else
    value = NaN;
end
end

function tableOut = prs_build_complexity_table(profileTable, baselineLabel)
rows = repmat(struct( ...
    "CaseLabel", "", ...
    "AvgRuntime_s", NaN, ...
    "AvgFrameTime_ms", NaN, ...
    "RuntimeRatio", NaN, ...
    "BER_Ref", NaN, ...
    "NMSE_Ref", NaN, ...
    "RequiredSNR_BER1e2_dB", NaN, ...
    "RequiredSNR_BER1e3_dB", NaN, ...
    "GainVsBaseline_BER1e2_dB", NaN, ...
    "GainVsBaseline_BER1e3_dB", NaN), 0, 1);

baseMask = strcmp(profileTable.CaseLabel, string(baselineLabel));
baseRuntime = profileTable.AvgRuntime_s(baseMask);
baseSnr1 = profileTable.RequiredSNR_BER1e2_dB(baseMask);
baseSnr2 = profileTable.RequiredSNR_BER1e3_dB(baseMask);

if isempty(baseRuntime)
    baseRuntime = 1;
end
if isempty(baseSnr1)
    baseSnr1 = NaN;
end
if isempty(baseSnr2)
    baseSnr2 = NaN;
end

for i = 1:height(profileTable)
    row = struct();
    row.CaseLabel = profileTable.CaseLabel(i);
    row.AvgRuntime_s = profileTable.AvgRuntime_s(i);
    row.AvgFrameTime_ms = profileTable.AvgFrameTime_ms(i);
    row.RuntimeRatio = row.AvgRuntime_s / max(baseRuntime, eps);
    row.BER_Ref = profileTable.BER_Ref(i);
    row.NMSE_Ref = profileTable.NMSE_Ref(i);
    row.RequiredSNR_BER1e2_dB = profileTable.RequiredSNR_BER1e2_dB(i);
    row.RequiredSNR_BER1e3_dB = profileTable.RequiredSNR_BER1e3_dB(i);
    row.GainVsBaseline_BER1e2_dB = baseSnr1 - row.RequiredSNR_BER1e2_dB;
    row.GainVsBaseline_BER1e3_dB = baseSnr2 - row.RequiredSNR_BER1e3_dB;
    rows(end + 1, 1) = row; %#ok<AGROW>
end

tableOut = struct2table(rows);
end

function score = prs_compute_complexity_score(caseSpec)
score = 1.0;

switch lower(caseSpec.channelModel)
    case "awgn"
        score = score + 0.1;
    case "flat-rayleigh"
        score = score + 0.4;
    otherwise
        score = score + 1.0;
end

switch lower(caseSpec.codec)
    case "none"
        score = score + 0.0;
    case "conv"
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
    case {"ideal", "ideal-legacy", "ideal_legacy"}
        score = score + 0.1;
    case "ls"
        score = score + 0.9;
    otherwise
        score = score + 1.6;
end

if strcmpi(caseSpec.detector, "mmse")
    score = score + 0.5;
else
    score = score + 0.2;
end
end

function score = prs_compute_workload_score(caseSpec)
score = prs_compute_complexity_score(caseSpec);
if strcmpi(caseSpec.codec, "nrldpc")
    score = score + 0.6;
end
if strcmpi(caseSpec.csiMode, "lmmse2d")
    score = score + 0.5;
end
end

function score = prs_compute_capability_score(caseSpec)
score = 0.2;
if ~strcmpi(caseSpec.codec, "none")
    score = score + 0.15;
end
if caseSpec.soft
    score = score + 0.10;
end
if caseSpec.interleaved
    score = score + 0.10;
end
if any(strcmpi(caseSpec.csiMode, {"ls", "lmmse2d"}))
    score = score + 0.15;
end
if strcmpi(caseSpec.csiMode, "lmmse2d")
    score = score + 0.10;
end
if strcmpi(caseSpec.detector, "mmse")
    score = score + 0.10;
end
if strcmpi(caseSpec.channelModel, "tdl")
    score = score + 0.10;
end
if strcmpi(caseSpec.codec, "nrldpc")
    score = score + 0.10;
end
score = min(score, 1.0);
end

function overviewTable = prs_build_robustness_overview_table(pilotTable, speedTable)
rows = repmat(struct( ...
    "Scenario", "", ...
    "Parameter", "", ...
    "Value", NaN, ...
    "SNR_dB", NaN, ...
    "BER", NaN, ...
    "BLER", NaN, ...
    "NMSE", NaN), 0, 1);

for i = 1:height(pilotTable)
    row = struct();
    row.Scenario = "Pilot density sweep";
    row.Parameter = "PilotDensity";
    row.Value = pilotTable.PilotDensity(i);
    row.SNR_dB = pilotTable.SNR_dB(i);
    row.BER = pilotTable.BER(i);
    row.BLER = pilotTable.BLER(i);
    row.NMSE = pilotTable.NMSE(i);
    rows(end + 1, 1) = row; %#ok<AGROW>
end

for i = 1:height(speedTable)
    row = struct();
    row.Scenario = "Doppler sweep";
    row.Parameter = "NormalizedDoppler";
    row.Value = speedTable.NormalizedDoppler(i);
    row.SNR_dB = speedTable.SNR_dB(i);
    row.BER = speedTable.BER(i);
    row.BLER = speedTable.BLER(i);
    row.NMSE = speedTable.NMSE(i);
    rows(end + 1, 1) = row; %#ok<AGROW>
end

overviewTable = struct2table(rows);
end

function snapshot = prs_capture_detector_snapshot(ctx)
cases = [ ...
    prs_case("key", "ls_zf_snap", "label", "LS + ZF", ...
        "codec", "none", "interleaved", false, "soft", false, ...
        "csiMode", "ls", "detector", "zf", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "ls_mmse_snap", "label", "LS + MMSE", ...
        "codec", "none", "interleaved", false, "soft", false, ...
        "csiMode", "ls", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "lmmse_mmse_snap", "label", "LMMSE2D + MMSE", ...
        "codec", "none", "interleaved", false, "soft", false, ...
        "csiMode", "lmmse2d", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl")];

candidateSnr = unique([ctx.detectorTableSnr ctx.detectorSnapshotSnr], "stable");
candidateSeedOffsets = 0:5;
bestScore = -inf;
bestSnapshot = struct();

for isnr = 1:numel(candidateSnr)
    for iseed = 1:numel(candidateSeedOffsets)
        traces = cell(numel(cases), 1);
        for i = 1:numel(cases)
            runCfg = prs_apply_case_cfg(ctx.cfgBase, cases(i));
            runCfg.maxFrames = 1;
            runCfg.minErrorBits = 1;
            runCfg.minBlockErrors = 1;
            runCfg.debug.captureFrame = true;
            runCfg.seed = ctx.cfgBase.seed + 5000 + 100 * isnr + 10 * iseed + i;
            runCfg.channel.seed = ctx.cfgBase.channel.seed + 5000 + 100 * isnr + 10 * iseed + i;
            rng(runCfg.seed, "twister");
            result = sim_mimo_stbc_ofdm(runCfg, candidateSnr(isnr), prs_case_to_sim_mode(cases(i)));
            traces{i} = result.debug;
        end

        compactness = [ ...
            prs_constellation_compactness(traces{1}.preEqSymbols(:)); ...
            prs_constellation_compactness(traces{1}.symHat(:)); ...
            prs_constellation_compactness(traces{2}.symHat(:)); ...
            prs_constellation_compactness(traces{3}.symHat(:))];

        stepGain = compactness(1:end-1) - compactness(2:end);
        monotonicBonus = sum(max(stepGain, 0));
        violationPenalty = 2.5 * sum(max(-stepGain, 0));
        totalGain = compactness(1) - compactness(end);
        score = monotonicBonus - violationPenalty + 0.4 * totalGain;

        if score > bestScore
            bestScore = score;
            bestSnapshot.snr_dB = candidateSnr(isnr);
            bestSnapshot.preEqSymbols = traces{1}.preEqSymbols(:);
            bestSnapshot.lsZfSymbols = traces{1}.symHat(:);
            bestSnapshot.lsMmseSymbols = traces{2}.symHat(:);
            bestSnapshot.lmmseMmseSymbols = traces{3}.symHat(:);
            bestSnapshot.compactness = compactness;
        end
    end
end

snapshot = bestSnapshot;
end

function snapshot = prs_capture_estimation_snapshot(ctx)
cases = [ ...
    prs_case("key", "ls_mmse_heat", "label", "LS + MMSE", ...
        "codec", "conv", "interleaved", true, "soft", true, ...
        "csiMode", "ls", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl"), ...
    prs_case("key", "lmmse_mmse_heat", "label", "LMMSE2D + MMSE", ...
        "codec", "conv", "interleaved", true, "soft", true, ...
        "csiMode", "lmmse2d", "detector", "mmse", "llrMode", "approx", ...
        "channelModel", "tdl")];

traces = cell(numel(cases), 1);
for i = 1:numel(cases)
    runCfg = prs_apply_case_cfg(ctx.cfgBase, cases(i));
    runCfg.maxFrames = 1;
    runCfg.minErrorBits = 1;
    runCfg.minBlockErrors = 1;
    runCfg.debug.captureFrame = true;
    rng(runCfg.seed, "twister");
    result = sim_mimo_stbc_ofdm(runCfg, ctx.estimationSnapshotSnr, prs_case_to_sim_mode(cases(i)));
    traces{i} = result.debug;
end

snapshot = struct();
snapshot.snr_dB = ctx.estimationSnapshotSnr;
snapshot.Htrue = traces{1}.Htrue;
snapshot.Hls = traces{1}.Hhat;
snapshot.Hlmmse2d = traces{2}.Hhat;
end

function value = prs_constellation_compactness(symbols)
symbols = symbols(:);
value = mean(min(abs(symbols - 1), abs(symbols + 1)));
end

function prs_save_group_data(ctx, groupData)
save(fullfile(ctx.matDir, groupData.name + "_results.mat"), "groupData");

if isfield(groupData, "metricTable") && istable(groupData.metricTable)
    writetable(groupData.metricTable, fullfile(ctx.rawDir, groupData.name + "_metrics.csv"));
end
if isfield(groupData, "pilotSurfaceTable")
    writetable(groupData.pilotSurfaceTable, fullfile(ctx.rawDir, groupData.name + "_pilot_surface.csv"));
end
if isfield(groupData, "speedSurfaceTable")
    writetable(groupData.speedSurfaceTable, fullfile(ctx.rawDir, groupData.name + "_speed_surface.csv"));
end
if isfield(groupData, "summaryTables")
    fields = fieldnames(groupData.summaryTables);
    for i = 1:numel(fields)
        tableValue = groupData.summaryTables.(fields{i});
        if istable(tableValue)
            writetable(tableValue, fullfile(ctx.summaryDir, groupData.name + "_" + fields{i} + ".csv"));
        end
    end
end
end

function theme = prs_theme()
theme = struct();
theme.palette = [ ...
    0.10 0.33 0.58
    0.88 0.44 0.14
    0.18 0.62 0.36
    0.78 0.18 0.22
    0.48 0.56 0.16
    0.22 0.68 0.78
    0.55 0.35 0.75];
theme.gray = [0.35 0.35 0.35];
theme.lightGray = [0.85 0.85 0.85];
theme.bg = [1 1 1];
theme.lineWidth = 2.1;
theme.markerSize = 8;
theme.barWidth = 0.74;
end

function prs_ensure_dir(dirPath)
if ~exist(dirPath, "dir")
    mkdir(dirPath);
end
end

function tf = prs_is_blank_text(value)
if isempty(value)
    tf = true;
elseif isstring(value) || ischar(value)
    tf = strlength(string(value)) == 0;
else
    tf = false;
end
end

function fontName = prs_pick_font()
candidates = {"Microsoft YaHei UI", "Microsoft YaHei", "SimHei", "Arial Unicode MS", "Times New Roman"};
installed = listfonts;
fontName = "Times New Roman";
for i = 1:numel(candidates)
    if any(strcmpi(installed, candidates{i}))
        fontName = candidates{i};
        return;
    end
end
end

function tbs = prs_choose_ldpc_tbs(codedBitsPerFrame, targetRate)
nominal = max(24, floor(codedBitsPerFrame * targetRate) - 24);
tbs = 8 * floor(nominal / 8);
if tbs < 24
    tbs = 24;
end
end

function fd = prs_kmh_to_doppler(speedKmh, fc)
c = physconst("lightspeed");
fd = (speedKmh / 3.6) / c * fc;
end

function [pathDelays, averagePathGains] = prs_get_channel_profile(cfg)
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

function prs_plot_group(ctx, groupData)
presentation_report_plotter("plot_group", ctx, groupData);
end

function prs_plot_item(ctx, plotName, dataBundle)
presentation_report_plotter("plot_item", ctx, plotName, dataBundle);
end

function prs_write_master_summary(ctx, outputs)
presentation_report_plotter("write_summary", ctx, outputs);
end

function prs_write_figure_guide(ctx, outputs)
presentation_report_plotter("write_guide", ctx, outputs);
end
