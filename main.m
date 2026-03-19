clc; clear; close all;

cfg = default_sim_config();
snr_dB = -6:1:8;
resultDir = fullfile(pwd, 'results');
if ~exist(resultDir, 'dir')
    mkdir(resultDir);
end

cases = [
    struct('name', 'Uncoded-Ideal-ZF', 'coded', false, 'interleaved', false, ...
           'soft', false, 'csiMode', 'ideal', 'detector', 'zf', ...
           'label', 'Uncoded, Ideal CSI, ZF')
    struct('name', 'Uncoded-LS-ZF', 'coded', false, 'interleaved', false, ...
           'soft', false, 'csiMode', 'ls', 'detector', 'zf', ...
           'label', 'Uncoded, LS CSI, ZF')
    struct('name', 'Coded-Hard-LS-ZF', 'coded', true, 'interleaved', true, ...
           'soft', false, 'csiMode', 'ls', 'detector', 'zf', ...
           'label', 'Coded, Hard, LS CSI, ZF')
    struct('name', 'Coded-Soft-LS-ZF', 'coded', true, 'interleaved', true, ...
           'soft', true, 'csiMode', 'ls', 'detector', 'zf', ...
           'label', 'Coded, Soft, LS CSI, ZF')
    struct('name', 'Coded-Soft-LS-MMSE', 'coded', true, 'interleaved', true, ...
           'soft', true, 'csiMode', 'ls', 'detector', 'mmse', ...
           'label', 'Coded, Soft, LS CSI, MMSE')
    struct('name', 'Coded-Soft-Ideal-MMSE', 'coded', true, 'interleaved', true, ...
           'soft', true, 'csiMode', 'ideal', 'detector', 'mmse', ...
           'label', 'Coded, Soft, Ideal CSI, MMSE')
];

ber = zeros(numel(cases), numel(snr_dB));

for icase = 1:numel(cases)
    fprintf('\n=== %s ===\n', cases(icase).name);
    for isnr = 1:numel(snr_dB)
        ber(icase, isnr) = sim_mimo_stbc_ofdm(cfg, snr_dB(isnr), cases(icase));
        fprintf('SNR = %2d dB, BER = %.4e\n', snr_dB(isnr), ber(icase, isnr));
    end
end

plot_ber_results(snr_dB, ber, cases, resultDir);
write_result_table(snr_dB, ber, cases, fullfile(resultDir, 'ber_results.csv'));

function plot_ber_results(snr_dB, ber, cases, resultDir)
colors = [
    0.122 0.467 0.706
    0.682 0.780 0.909
    0.890 0.467 0.761
    0.090 0.745 0.812
    0.180 0.545 0.341
    0.839 0.153 0.157
];
markers = {'o', 's', '^', 'd', 'x', 'p'};

% 防止 log(0)
plotBer = max(ber, 1e-6);
snrFine = linspace(min(snr_dB), max(snr_dB), 300);

%% ========= 自动计算全局纵轴 =========
validBer = ber(ber > 0);
if isempty(validBer)
    yLimitsGlobal = [1e-6 1];
else
    yMin = 10^floor(log10(min(validBer)));
    yMax = 10^ceil(log10(max(validBer)));
    yLimitsGlobal = [max(yMin, 1e-6), min(yMax, 1)];
    if yLimitsGlobal(1) == yLimitsGlobal(2)
        yLimitsGlobal(1) = max(yLimitsGlobal(1) / 10, 1e-6);
        yLimitsGlobal(2) = min(yLimitsGlobal(2) * 10, 1);
    end
end

%% ========= 右侧局部图纵轴：只看 LS-CSI 改进链 =========
keyIdx = [2 3 4 5];   % Uncoded-LS-ZF / Hard / Soft / Soft+MMSE
keyBer = ber(keyIdx, :);
validKey = keyBer(keyBer > 0);
if isempty(validKey)
    yLimitsZoom = [1e-6 1e-1];
else
    yMinZoom = 10^floor(log10(min(validKey)));
    yMaxZoom = 10^ceil(log10(max(validKey)));
    yLimitsZoom = [max(yMinZoom, 1e-5), min(yMaxZoom, 1)];
    if yLimitsZoom(1) == yLimitsZoom(2)
        yLimitsZoom(1) = max(yLimitsZoom(1) / 10, 1e-6);
        yLimitsZoom(2) = min(yLimitsZoom(2) * 10, 1);
    end
end

% 为了避免右图范围过大，可人工再收一点
if yLimitsZoom(1) < 1e-4
    yLimitsZoom(1) = 1e-4;
end

%% ========= 图1：总览 + 局部放大 =========
fig1 = figure('Color', 'w', 'Position', [100 100 1180 650]);
tiledlayout(1, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

% ----- 左图：全局总览 -----
nexttile;
hold on;
for icase = 1:numel(cases)
    logCurve = interp1(snr_dB, log10(plotBer(icase, :)), snrFine, 'pchip');
    semilogy(snrFine, 10.^logCurve, '-', ...
        'Color', colors(icase, :), ...
        'LineWidth', 2.0);
    semilogy(snr_dB, plotBer(icase, :), ...
        'LineStyle', 'none', ...
        'Marker', markers{icase}, ...
        'Color', colors(icase, :), ...
        'MarkerSize', 6.5, ...
        'MarkerFaceColor', colors(icase, :), ...
        'MarkerEdgeColor', 'w', ...
        'LineWidth', 1.0);
end
grid on;
grid minor;
xlabel('SNR (dB)', 'FontWeight', 'bold');
ylabel('BER', 'FontWeight', 'bold');
title('BER Overview', 'FontWeight', 'bold');
legend({cases.label}, 'Location', 'southwest', 'FontSize', 9);
ylim(yLimitsGlobal);
xlim([min(snr_dB) max(snr_dB)]);
set(gca, 'LineWidth', 1, 'FontName', 'Times New Roman', 'FontSize', 11);

% ----- 右图：局部放大（LS-CSI 改进链）-----
nexttile;
hold on;
for i = 1:numel(keyIdx)
    icase = keyIdx(i);
    logCurve = interp1(snr_dB, log10(plotBer(icase, :)), snrFine, 'pchip');
    semilogy(snrFine, 10.^logCurve, '-', ...
        'Color', colors(icase, :), ...
        'LineWidth', 2.2);
    semilogy(snr_dB, plotBer(icase, :), ...
        'LineStyle', 'none', ...
        'Marker', markers{icase}, ...
        'Color', colors(icase, :), ...
        'MarkerSize', 7, ...
        'MarkerFaceColor', colors(icase, :), ...
        'MarkerEdgeColor', 'w', ...
        'LineWidth', 1.0);
end
grid on;
grid minor;
xlabel('SNR (dB)', 'FontWeight', 'bold');
ylabel('BER', 'FontWeight', 'bold');
title('LS-CSI Improvement Path (Zoomed)', 'FontWeight', 'bold');
legend({cases(keyIdx).label}, 'Location', 'southwest', 'FontSize', 9);
ylim(yLimitsZoom);   % 关键：右图单独缩放
xlim([min(snr_dB) max(snr_dB)]);
set(gca, 'LineWidth', 1, 'FontName', 'Times New Roman', 'FontSize', 11);

annotation(fig1, 'textbox', [0.09 0.93 0.82 0.05], ...
    'String', '2x2 STBC MIMO-OFDM: impact of CSI quality, coding, soft decoding, and MMSE detection', ...
    'EdgeColor', 'none', 'FontSize', 13, 'FontWeight', 'bold');

exportgraphics(fig1, fullfile(resultDir, 'ber_overview.png'), 'Resolution', 300);

%% ========= 图2：只看 coded 曲线，进一步放大 =========
codedIdx = [3 4 5 6];   % Hard-LS-ZF / Soft-LS-ZF / Soft-LS-MMSE / Soft-Ideal-MMSE
codedBer = ber(codedIdx, :);
validCoded = codedBer(codedBer > 0);
if isempty(validCoded)
    yLimitsCoded = [1e-6 1e-2];
else
    yMinCoded = 10^floor(log10(min(validCoded)));
    yMaxCoded = 10^ceil(log10(max(validCoded)));
    yLimitsCoded = [max(yMinCoded, 1e-6), min(yMaxCoded, 1)];
    if yLimitsCoded(1) == yLimitsCoded(2)
        yLimitsCoded(1) = max(yLimitsCoded(1) / 10, 1e-6);
        yLimitsCoded(2) = min(yLimitsCoded(2) * 10, 1);
    end
end

fig2 = figure('Color', 'w', 'Position', [120 120 920 580]);
hold on;
for i = 1:numel(codedIdx)
    icase = codedIdx(i);
    logCurve = interp1(snr_dB, log10(plotBer(icase, :)), snrFine, 'pchip');
    semilogy(snrFine, 10.^logCurve, '-', ...
        'Color', colors(icase, :), ...
        'LineWidth', 2.2);
    semilogy(snr_dB, plotBer(icase, :), ...
        'LineStyle', 'none', ...
        'Marker', markers{icase}, ...
        'Color', colors(icase, :), ...
        'MarkerSize', 7, ...
        'MarkerFaceColor', colors(icase, :), ...
        'MarkerEdgeColor', 'w', ...
        'LineWidth', 1.0);
end
grid on;
grid minor;
xlabel('SNR (dB)', 'FontWeight', 'bold');
ylabel('BER', 'FontWeight', 'bold');
title('Coded Schemes Comparison', 'FontWeight', 'bold');
legend({cases(codedIdx).label}, 'Location', 'southwest', 'FontSize', 9);
ylim(yLimitsCoded);
xlim([min(snr_dB) max(snr_dB)]);
set(gca, 'LineWidth', 1, 'FontName', 'Times New Roman', 'FontSize', 11);

exportgraphics(fig2, fullfile(resultDir, 'ber_coded_zoom.png'), 'Resolution', 300);

%% ========= 图3：4 dB柱状图 =========
fig3 = figure('Color', 'w', 'Position', [140 140 900 560]);
hold on;

idx4dB = find(snr_dB == 4, 1);
if isempty(idx4dB)
    warning('snr_dB 中没有 4 dB，柱状图未生成。');
    return;
end

barData = [
    ber(2, idx4dB)
    ber(3, idx4dB)
    ber(4, idx4dB)
    ber(5, idx4dB)
];
barColors = colors([2 3 4 5], :);

b = bar(barData, 'FaceColor', 'flat');
for i = 1:size(barColors, 1)
    b.CData(i, :) = barColors(i, :);
end

set(gca, 'XTickLabel', {'Uncoded', 'Hard', 'Soft', 'Soft+MMSE'});
set(gca, 'YScale', 'log');
grid on;
grid minor;
ylabel('BER at 4 dB', 'FontWeight', 'bold');
title('What Improves BER Most at 4 dB', 'FontWeight', 'bold');
set(gca, 'LineWidth', 1, 'FontName', 'Times New Roman', 'FontSize', 11);

positiveBar = barData(barData > 0);
if ~isempty(positiveBar)
    yMinBar = 10^floor(log10(min(positiveBar)));
    yMaxBar = 10^ceil(log10(max(positiveBar)));
    ylim([max(yMinBar / 1.5, 1e-6), min(yMaxBar * 1.8, 1)]);
end

for i = 1:numel(barData)
    yText = max(barData(i) * 1.25, 1.2e-6);
    text(i, yText, sprintf('%.2e', barData(i)), ...
        'HorizontalAlignment', 'center', 'FontSize', 9);
end

exportgraphics(fig3, fullfile(resultDir, 'ber_gain_at_4dB.png'), 'Resolution', 300);
end
