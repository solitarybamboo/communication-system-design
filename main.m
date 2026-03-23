clc; clear; close all;

cfg = default_sim_config();
rng(cfg.seed);

snr_dB = -12:0.5:5;
resultDir = fullfile(pwd, 'results');
if ~exist(resultDir, 'dir')
    mkdir(resultDir);
end

cases = [
    struct('name', 'Baseline-Conv-LS-ZF', ...
           'codec', 'conv', 'coded', true, 'interleaved', true, 'soft', true, ...
           'csiMode', 'ls', 'detector', 'zf', 'llrMode', 'approx', ...
           'label', 'Conv, LS, ZF')
    struct('name', 'Baseline-Conv-LS-MMSE', ...
           'codec', 'conv', 'coded', true, 'interleaved', true, 'soft', true, ...
           'csiMode', 'ls', 'detector', 'mmse', 'llrMode', 'approx', ...
           'label', 'Conv, LS, MMSE')
    struct('name', 'NRLDPC-Ideal-MMSE', ...
           'codec', 'nrldpc', 'coded', true, 'interleaved', true, 'soft', true, ...
           'csiMode', 'ideal', 'detector', 'mmse', 'llrMode', 'maxlog', ...
           'label', 'NR-LDPC, Ideal CSI, MMSE')
    struct('name', 'NRLDPC-LS-MMSE', ...
           'codec', 'nrldpc', 'coded', true, 'interleaved', true, 'soft', true, ...
           'csiMode', 'ls', 'detector', 'mmse', 'llrMode', 'maxlog', ...
           'label', 'NR-LDPC, LS, MMSE')
    struct('name', 'NRLDPC-LMMSE2D-ZF', ...
           'codec', 'nrldpc', 'coded', true, 'interleaved', true, 'soft', true, ...
           'csiMode', 'lmmse2d', 'detector', 'zf', 'llrMode', 'maxlog', ...
           'label', 'NR-LDPC, 2D-LMMSE, ZF')
    struct('name', 'NRLDPC-LMMSE2D-MMSE', ...
           'codec', 'nrldpc', 'coded', true, 'interleaved', true, 'soft', true, ...
           'csiMode', 'lmmse2d', 'detector', 'mmse', 'llrMode', 'maxlog', ...
           'label', 'NR-LDPC, 2D-LMMSE, MMSE')
];

metrics.ber = zeros(numel(cases), numel(snr_dB));
metrics.bler = zeros(numel(cases), numel(snr_dB));
metrics.nmse = zeros(numel(cases), numel(snr_dB));

for icase = 1:numel(cases)
    fprintf('\n=== %s ===\n', cases(icase).name);
    for isnr = 1:numel(snr_dB)
        runCfg = cfg;
        runCfg.csiMode = cases(icase).csiMode;
        runCfg.detectorMode = cases(icase).detector;
        runCfg.llr.mode = cases(icase).llrMode;

        result = sim_mimo_stbc_ofdm(runCfg, snr_dB(isnr), cases(icase));
        metrics.ber(icase, isnr) = result.ber;
        metrics.bler(icase, isnr) = result.bler;
        metrics.nmse(icase, isnr) = result.nmse;

        fprintf(['SNR = %2d dB | BER = %.4e | BLER = %.4e | NMSE = %.4e | ' ...
                 'Frames = %d\n'], ...
                snr_dB(isnr), result.ber, result.bler, result.nmse, result.frames);
    end
end

plot_ber_results(snr_dB, metrics, cases, resultDir);
write_result_tables(snr_dB, metrics, cases, resultDir);

function plot_ber_results(snr_dB, metrics, cases, resultDir)
colors = lines(numel(cases));
markers = {'o', 's', '^', 'd', 'x', 'p', 'h', 'v'};

draw_metric_figure(snr_dB, metrics.ber, cases, colors, markers, ...
    'BER', 'BER Overview', fullfile(resultDir, 'ber_overview.png'));
draw_metric_figure(snr_dB, metrics.bler, cases, colors, markers, ...
    'BLER', 'BLER Overview', fullfile(resultDir, 'bler_overview.png'));
draw_metric_figure(snr_dB, metrics.nmse, cases, colors, markers, ...
    'NMSE', 'Channel NMSE Overview', fullfile(resultDir, 'nmse_overview.png'));
end

function draw_metric_figure(snr_dB, metricData, cases, colors, markers, ylabelText, titleText, filePath)
fig = figure('Color', 'w', 'Position', [100 100 900 560]);
hold on;

metricPlot = max(metricData, 1e-8);
for icase = 1:numel(cases)
    semilogy(snr_dB, metricPlot(icase, :), '-o', ...
        'LineWidth', 1.8, ...
        'Marker', markers{mod(icase - 1, numel(markers)) + 1}, ...
        'Color', colors(icase, :), ...
        'MarkerFaceColor', colors(icase, :), ...
        'DisplayName', cases(icase).label);
end

grid on;
grid minor;
xlabel('SNR (dB)', 'FontWeight', 'bold');
ylabel(ylabelText, 'FontWeight', 'bold');
title(titleText, 'FontWeight', 'bold');
legend('Location', 'southwest', 'FontSize', 9);
set(gca, 'YScale', 'log', 'LineWidth', 1, 'FontName', 'Times New Roman', 'FontSize', 11);
xlim([min(snr_dB) max(snr_dB)]);

exportgraphics(fig, filePath, 'Resolution', 300);
end

function write_result_tables(snr_dB, metrics, cases, resultDir)
write_metric_table(snr_dB, metrics.ber, cases, fullfile(resultDir, 'ber_results.csv'));
write_metric_table(snr_dB, metrics.bler, cases, fullfile(resultDir, 'bler_results.csv'));
write_metric_table(snr_dB, metrics.nmse, cases, fullfile(resultDir, 'nmse_results.csv'));

caseNames = strings(numel(cases) * numel(snr_dB), 1);
snrCol = zeros(numel(cases) * numel(snr_dB), 1);
berCol = zeros(numel(cases) * numel(snr_dB), 1);
blerCol = zeros(numel(cases) * numel(snr_dB), 1);
nmseCol = zeros(numel(cases) * numel(snr_dB), 1);

idx = 0;
for icase = 1:numel(cases)
    for isnr = 1:numel(snr_dB)
        idx = idx + 1;
        caseNames(idx) = cases(icase).name;
        snrCol(idx) = snr_dB(isnr);
        berCol(idx) = metrics.ber(icase, isnr);
        blerCol(idx) = metrics.bler(icase, isnr);
        nmseCol(idx) = metrics.nmse(icase, isnr);
    end
end

summaryTable = table(caseNames, snrCol, berCol, blerCol, nmseCol, ...
    'VariableNames', {'Case', 'SNR_dB', 'BER', 'BLER', 'NMSE'});
writetable(summaryTable, fullfile(resultDir, 'results_summary.csv'));
end

function write_metric_table(snr_dB, metricData, cases, filePath)
varNames = cell(1, numel(snr_dB) + 1);
varNames{1} = 'Case';
for i = 1:numel(snr_dB)
    varNames{i + 1} = matlab.lang.makeValidName(sprintf('SNR_%ddB', snr_dB(i)));
end

data = cell(numel(cases), numel(snr_dB) + 1);
for icase = 1:numel(cases)
    data{icase, 1} = cases(icase).name;
    for isnr = 1:numel(snr_dB)
        data{icase, isnr + 1} = metricData(icase, isnr);
    end
end

resultTable = cell2table(data, 'VariableNames', varNames);
writetable(resultTable, filePath);
end
