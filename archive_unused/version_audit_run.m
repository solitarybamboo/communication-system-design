function version_audit_run(versionKey, sourceDir, auditRoot)
% Collect comparable metrics for one project version snapshot.

if nargin ~= 3
    error('version_audit_run requires versionKey, sourceDir, and auditRoot.');
end

workspaceRoot = fileparts(mfilename('fullpath'));
versionKey = char(string(versionKey));
sourceDir = char(string(sourceDir));
auditRoot = char(string(auditRoot));

if ~isfolder(sourceDir)
    error('Source directory does not exist: %s', sourceDir);
end
if ~isfolder(auditRoot)
    mkdir(auditRoot);
end

restoredefaultpath;
addpath(workspaceRoot);
addpath(sourceDir);
rehash;

formalSnr = -2:2:12;
rng(20260320, 'twister');

switch versionKey
    case 'baseline_8281cb3'
        [metrics, diagnostics] = run_baseline_audit(versionKey, formalSnr);
    case 'enhanced_84cd69e'
        [metrics, diagnostics] = run_enhanced_audit(versionKey, formalSnr);
    case 'current_workspace'
        [metrics, diagnostics] = run_current_audit(versionKey, formalSnr);
    otherwise
        error('Unsupported versionKey: %s', versionKey);
end

metrics = sortrows(metrics, {'Stage', 'Case', 'SNR_dB'});
diagnostics = sortrows(diagnostics, {'Diagnostic'});

writetable(metrics, fullfile(auditRoot, [versionKey '_metrics.csv']));
writetable(diagnostics, fullfile(auditRoot, [versionKey '_diagnostics.csv']));
end

function [metrics, diagnostics] = run_baseline_audit(versionKey, formalSnr)
rows = empty_metric_rows();
diagRows = empty_diagnostic_rows();

Nfft = 64;
cpLen = 16;
infoBits = 64000;

cases = {
    'Uncoded', @(snr) sim_mimo_alamouti_ofdm(infoBits * 2, Nfft, cpLen, snr)
    'Coded-Hard', @(snr) sim_mimo_alamouti_ofdm_coded_hard(infoBits, Nfft, cpLen, snr)
    'Coded-Soft', @(snr) sim_mimo_alamouti_ofdm_coded(infoBits, Nfft, cpLen, snr)
};

for icase = 1:size(cases, 1)
    caseName = cases{icase, 1};
    runner = cases{icase, 2};
    for isnr = 1:numel(formalSnr)
        berValue = runner(formalSnr(isnr));
        rows(end + 1, 1) = make_metric_row(versionKey, 'formal', caseName, formalSnr(isnr), ...
            berValue, NaN, NaN, NaN, 'Legacy AWGN Alamouti baseline'); %#ok<AGROW>
    end
end

diagRows(end + 1, 1) = make_diagnostic_row(versionKey, 'baseline_info_bits', 'PASS', infoBits, ...
    sprintf('Using %d information bits per coded baseline run.', infoBits), ...
    'Matches the legacy coded-path budget with reduced runtime.'); %#ok<AGROW>
diagRows(end + 1, 1) = make_diagnostic_row(versionKey, 'baseline_metrics_scope', 'PASS', NaN, ...
    'BLER and NMSE unavailable in 8281cb3 baseline.', ...
    'These columns are intentionally left as NaN for legacy runs.'); %#ok<AGROW>

metrics = struct2table(rows);
diagnostics = struct2table(diagRows);
end

function [metrics, diagnostics] = run_enhanced_audit(versionKey, formalSnr)
rows = empty_metric_rows();
diagRows = empty_diagnostic_rows();

cfg = default_sim_config();
cfg = apply_audit_cfg(cfg, 'formal');
set_global_seed(cfg);

cases = [
    struct('name', 'Uncoded-Ideal-ZF', ...
           'coded', false, 'interleaved', false, 'soft', false, ...
           'csiMode', 'ideal', 'detector', 'zf', 'label', 'Uncoded ideal')
    struct('name', 'Uncoded-LS-ZF', ...
           'coded', false, 'interleaved', false, 'soft', false, ...
           'csiMode', 'ls', 'detector', 'zf', 'label', 'Uncoded LS')
    struct('name', 'Coded-Soft-LS-MMSE', ...
           'coded', true, 'interleaved', true, 'soft', true, ...
           'csiMode', 'ls', 'detector', 'mmse', 'label', 'Conv soft LS MMSE')
    struct('name', 'Coded-Soft-Ideal-MMSE', ...
           'coded', true, 'interleaved', true, 'soft', true, ...
           'csiMode', 'ideal', 'detector', 'mmse', 'label', 'Conv soft ideal MMSE')
];

for icase = 1:numel(cases)
    for isnr = 1:numel(formalSnr)
        result = sim_mimo_stbc_ofdm(cfg, formalSnr(isnr), cases(icase));
        metric = normalize_result(result);
        rows(end + 1, 1) = make_metric_row(versionKey, 'formal', cases(icase).name, ... %#ok<AGROW>
            formalSnr(isnr), metric.ber, metric.bler, metric.nmse, metric.frames, ...
            'Committed enhanced STBC link');
    end
end

diagRows(end + 1, 1) = make_diagnostic_row(versionKey, 'formal_max_frames', 'PASS', cfg.maxFrames, ... %#ok<AGROW>
    sprintf('Formal audit uses maxFrames=%d.', cfg.maxFrames), ...
    'Configured through the audit wrapper for reproducible runtime.');
diagRows(end + 1, 1) = make_diagnostic_row(versionKey, 'formal_min_error_bits', 'PASS', cfg.minErrorBits, ... %#ok<AGROW>
    sprintf('Formal audit uses minErrorBits=%d.', cfg.minErrorBits), ...
    'Shared stopping rule across sim_mimo_stbc_ofdm-based runs.');

metrics = struct2table(rows);
diagnostics = struct2table(diagRows);
end

function [metrics, diagnostics] = run_current_audit(versionKey, formalSnr)
rows = empty_metric_rows();
diagRows = empty_diagnostic_rows();

formalCfg = default_sim_config();
formalCfg = apply_audit_cfg(formalCfg, 'formal');
set_global_seed(formalCfg);

formalCases = [
    make_current_case('Conv-Ideal-MMSE-Audit', 'conv', 'ideal', 'mmse', 'approx')
    make_current_case('Baseline-Conv-LS-MMSE', 'conv', 'ls', 'mmse', 'approx')
    make_current_case('NRLDPC-Ideal-MMSE', 'nrldpc', 'ideal', 'mmse', 'maxlog')
    make_current_case('NRLDPC-LS-MMSE', 'nrldpc', 'ls', 'mmse', 'maxlog')
    make_current_case('NRLDPC-LMMSE2D-MMSE', 'nrldpc', 'lmmse2d', 'mmse', 'maxlog')
];

for icase = 1:numel(formalCases)
    for isnr = 1:numel(formalSnr)
        result = sim_mimo_stbc_ofdm(formalCfg, formalSnr(isnr), formalCases(icase));
        metric = normalize_result(result);
        rows(end + 1, 1) = make_metric_row(versionKey, 'formal', formalCases(icase).name, ... %#ok<AGROW>
            formalSnr(isnr), metric.ber, metric.bler, metric.nmse, metric.frames, ...
            'Current workspace run');
    end
end

smokeCfg = default_sim_config();
smokeCfg = apply_audit_cfg(smokeCfg, 'smoke');
set_global_seed(smokeCfg);

smokeCases = [
    make_current_case('Baseline-Conv-LS-MMSE', 'conv', 'ls', 'mmse', 'approx')
    make_current_case('NRLDPC-Ideal-MMSE', 'nrldpc', 'ideal', 'mmse', 'maxlog')
    make_current_case('NRLDPC-LS-MMSE', 'nrldpc', 'ls', 'mmse', 'maxlog')
];

for icase = 1:numel(smokeCases)
    result = sim_mimo_stbc_ofdm(smokeCfg, 4, smokeCases(icase));
    metric = normalize_result(result);
    rows(end + 1, 1) = make_metric_row(versionKey, 'smoke', smokeCases(icase).name, ... %#ok<AGROW>
        4, metric.ber, metric.bler, metric.nmse, metric.frames, ...
        'Short smoke check at 4 dB');
end

loopback = run_ldpc_loopback_check(formalCfg);
diagRows(end + 1, 1) = make_diagnostic_row(versionKey, 'ldpc_loopback_bit_errors', loopback.status, ... %#ok<AGROW>
    loopback.bitErrors, sprintf('Bit errors: %d', loopback.bitErrors), loopback.notes);
diagRows(end + 1, 1) = make_diagnostic_row(versionKey, 'ldpc_loopback_block_error', loopback.status, ... %#ok<AGROW>
    double(loopback.blockError), sprintf('Block error flag: %d', loopback.blockError), loopback.notes);
diagRows(end + 1, 1) = make_diagnostic_row(versionKey, 'ldpc_toolbox_mode', 'PASS', ... %#ok<AGROW>
    double(formalCfg.ldpc.use5GToolbox), sprintf('5G Toolbox LDPC path: %d', formalCfg.ldpc.use5GToolbox), ...
    '1 means the true NR LDPC chain is active; 0 means fallback mode.');
diagRows(end + 1, 1) = make_diagnostic_row(versionKey, 'channel_toolbox_mode', 'PASS', ... %#ok<AGROW>
    double(formalCfg.channel.use5GToolbox), sprintf('5G Toolbox channel path: %d', formalCfg.channel.use5GToolbox), ...
    '1 means nrTDLChannel is active; 0 means static tapped fallback channel.');
diagRows(end + 1, 1) = make_diagnostic_row(versionKey, 'formal_max_frames', 'PASS', formalCfg.maxFrames, ... %#ok<AGROW>
    sprintf('Formal audit uses maxFrames=%d.', formalCfg.maxFrames), ...
    'Configured through the audit wrapper for reproducible runtime.');
diagRows(end + 1, 1) = make_diagnostic_row(versionKey, 'smoke_max_frames', 'PASS', smokeCfg.maxFrames, ... %#ok<AGROW>
    sprintf('Smoke audit uses maxFrames=%d.', smokeCfg.maxFrames), ...
    'Short run used to detect BER ~= 0.5 failures quickly.');

metrics = struct2table(rows);
diagnostics = struct2table(diagRows);
end

function cfg = apply_audit_cfg(cfg, mode)
switch mode
    case 'formal'
        if isfield(cfg, 'maxFrames')
            cfg.maxFrames = 24;
        end
        if isfield(cfg, 'minErrorBits')
            cfg.minErrorBits = 120;
        end
        if isfield(cfg, 'minBlockErrors')
            cfg.minBlockErrors = 6;
        end
    case 'smoke'
        if isfield(cfg, 'maxFrames')
            cfg.maxFrames = 12;
        end
        if isfield(cfg, 'minErrorBits')
            cfg.minErrorBits = 60;
        end
        if isfield(cfg, 'minBlockErrors')
            cfg.minBlockErrors = 4;
        end
    otherwise
        error('Unsupported audit mode: %s', mode);
end

if isfield(cfg, 'seed')
    cfg.seed = 2026;
end
end

function set_global_seed(cfg)
if isstruct(cfg) && isfield(cfg, 'seed')
    rng(cfg.seed, 'twister');
else
    rng(20260320, 'twister');
end
end

function simCase = make_current_case(name, codec, csiMode, detector, llrMode)
simCase = struct('name', name, ...
    'codec', codec, ...
    'coded', true, ...
    'interleaved', true, ...
    'soft', true, ...
    'csiMode', csiMode, ...
    'detector', detector, ...
    'llrMode', llrMode, ...
    'label', name);
end

function loopback = run_ldpc_loopback_check(cfg)
txBits = int8(randi([0 1], cfg.ldpc.transportBlockSize, 1));
[codedBits, codecMeta] = nrldpc_encode_frame(txBits, cfg);
llrValues = 20 * (1 - 2 * double(codedBits));
[bitsHat, blockError] = nrldpc_decode_frame(llrValues, codecMeta, cfg);

loopback = struct();
loopback.bitErrors = sum(bitsHat ~= txBits);
loopback.blockError = blockError;
if loopback.bitErrors == 0 && ~loopback.blockError
    loopback.status = 'PASS';
    loopback.notes = 'Loopback decode is error-free with strong synthetic LLRs.';
else
    loopback.status = 'FAIL';
    loopback.notes = 'LDPC loopback failed before the full link simulation.';
end
end

function metric = normalize_result(result)
metric = struct('ber', NaN, 'bler', NaN, 'nmse', NaN, 'frames', NaN);
if isstruct(result)
    metric.ber = result.ber;
    if isfield(result, 'bler')
        metric.bler = result.bler;
    end
    if isfield(result, 'nmse')
        metric.nmse = result.nmse;
    end
    if isfield(result, 'frames')
        metric.frames = result.frames;
    end
else
    metric.ber = result;
end
end

function rows = empty_metric_rows()
rows = repmat(struct( ...
    'VersionKey', "", ...
    'Stage', "", ...
    'Case', "", ...
    'SNR_dB', 0, ...
    'BER', NaN, ...
    'BLER', NaN, ...
    'NMSE', NaN, ...
    'Frames', NaN, ...
    'Notes', ""), 0, 1);
end

function row = make_metric_row(versionKey, stage, caseName, snrValue, berValue, blerValue, nmseValue, framesValue, notes)
row = struct( ...
    'VersionKey', string(versionKey), ...
    'Stage', string(stage), ...
    'Case', string(caseName), ...
    'SNR_dB', snrValue, ...
    'BER', berValue, ...
    'BLER', blerValue, ...
    'NMSE', nmseValue, ...
    'Frames', framesValue, ...
    'Notes', string(notes));
end

function rows = empty_diagnostic_rows()
rows = repmat(struct( ...
    'VersionKey', "", ...
    'Diagnostic', "", ...
    'Status', "", ...
    'ValueNumeric', NaN, ...
    'ValueText', "", ...
    'Notes', ""), 0, 1);
end

function row = make_diagnostic_row(versionKey, diagnostic, status, valueNumeric, valueText, notes)
row = struct( ...
    'VersionKey', string(versionKey), ...
    'Diagnostic', string(diagnostic), ...
    'Status', string(status), ...
    'ValueNumeric', valueNumeric, ...
    'ValueText', string(valueText), ...
    'Notes', string(notes));
end
