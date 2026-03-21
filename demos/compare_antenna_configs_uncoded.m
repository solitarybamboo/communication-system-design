%% 天线配置性能对比（无编码系统）
% 比较 SISO (1x1), SIMO (1x2), MISO (2x1), MIMO (2x2) 四种配置
% 在AWGN信道下的误比特率(BER)性能
%
% 仿真配置:
%   - 调制: BPSK
%   - 多址: OFDM
%   - 信道: AWGN
%   - 编码: 无（专注于空间分集增益）
%   - MISO/MIMO: Alamouti空时编码
%
% 运行:
%   - 推荐统一入口: run('main.m')
%   - 单独运行本脚本: run('compare_antenna_configs_uncoded.m')
%
% 作者: 通信系统设计仿真平台改进团队
% 版本: v2.3
% 日期: 2026-03-19

close all;

% 添加必要的路径（确保能找到src和simulation目录下的函数）
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(scriptDir);  % 项目根目录

% 调用init初始化路径（如果存在）
initPath = fullfile(projectRoot, 'init.m');
if isfile(initPath)
    run(initPath);
end

% 确保结果目录存在
resultsDir = fullfile(scriptDir, 'results');
if ~exist(resultsDir, 'dir')
    mkdir(resultsDir);
end



%% 打印标题
fprintf('╔═══════════════════════════════════════════════════════════════════════╗\n');
fprintf('║           MIMO-OFDM 天线配置性能对比仿真（无编码系统）                   ║\n');
fprintf('║           通信系统设计仿真平台 v2.3                                       ║\n');
fprintf('╚═══════════════════════════════════════════════════════════════════════╝\n\n');

%% 仿真参数
Nfft = 64;              % FFT点数
cpLen = 16;             % CP长度
totalBits = 100000;     % 仿真比特数（增加以获得更精确的BER统计）
snr_dB = 0:2:14;        % SNR范围

%% 预分配
num_snr = length(snr_dB);
ber_siso = zeros(1, num_snr);
ber_simo = zeros(1, num_snr);
ber_miso = zeros(1, num_snr);
ber_mimo = zeros(1, num_snr);

%% ==================== 仿真循环 ====================
fprintf('═══════════════════════════════════════════════════════════════════════\n');
fprintf('  仿真配置\n');
fprintf('═══════════════════════════════════════════════════════════════════════\n');
fprintf('  调制方式:   BPSK\n');
fprintf('  多址方式:   OFDM (Nfft=%d, CP=%d)\n', Nfft, cpLen);
fprintf('  信道模型:   AWGN\n');
fprintf('  空时编码:   Alamouti (MISO/MIMO)\n');
fprintf('  信道编码:   无（专注空间分集）\n');
fprintf('  总比特数:   %d\n', totalBits);
fprintf('  SNR范围:    %d dB ~ %d dB\n', snr_dB(1), snr_dB(end));
fprintf('═══════════════════════════════════════════════════════════════════════\n\n');

fprintf('  正在进行BER仿真...\n');
fprintf('┌────────┬───────────┬───────────┬───────────┬───────────┐\n');
fprintf('│ SNR(dB)│   SISO    │   SIMO    │   MISO    │   MIMO    │\n');
fprintf('│        │  (1x1)    │  (1x2)    │  (2x1)    │  (2x2)    │\n');
fprintf('├────────┼───────────┼───────────┼───────────┼───────────┤\n');

for i = 1:num_snr
    snr = snr_dB(i);

    % 运行各配置仿真
    ber_siso(i) = sim_siso_ofdm(totalBits, Nfft, cpLen, snr);
    ber_simo(i) = sim_simo_ofdm(totalBits, Nfft, cpLen, snr);
    ber_miso(i) = sim_miso_alamouti_ofdm(totalBits, Nfft, cpLen, snr);
    ber_mimo(i) = sim_mimo_alamouti_ofdm(totalBits, Nfft, cpLen, snr);

    fprintf('│  %4d  │ %.2e │ %.2e │ %.2e │ %.2e │\n', ...
        snr, ber_siso(i), ber_simo(i), ber_miso(i), ber_mimo(i));
end

fprintf('└────────┴───────────┴───────────┴───────────┴───────────┘\n');
fprintf('  仿真完成!\n\n');

%% ==================== Plot (Professional Style) ====================
% Handle zero values to avoid log(0)
min_ber = 1e-6;
ber_siso_plot = max(ber_siso, min_ber);
ber_simo_plot = max(ber_simo, min_ber);
ber_miso_plot = max(ber_miso, min_ber);
ber_mimo_plot = max(ber_mimo, min_ber);

% Professional color scheme (high contrast)
colors = [
    0.00, 0.45, 0.74;   % Deep blue - SISO
    0.85, 0.33, 0.10;   % Orange-red - SIMO
    0.47, 0.67, 0.19;   % Green - MISO
    0.49, 0.18, 0.56;   % Purple - MIMO
    0.30, 0.30, 0.30;   % Gray - Theory
];
markers = {'o', 's', 'd', '^', 'none'};
lineWidths = [2.5, 2.5, 2.5, 2.5, 2.0];

% Create high-quality figure
fig = figure('Position', [100 100 900 700], 'Name', 'Antenna Config Comparison (Uncoded)', ...
             'Color', 'white', 'Renderer', 'painters');

% Plot simulation curves
h1 = semilogy(snr_dB, ber_siso_plot, '-', 'Color', colors(1,:), ...
    'LineWidth', lineWidths(1), 'Marker', markers{1}, 'MarkerSize', 10, ...
    'MarkerFaceColor', colors(1,:), 'MarkerEdgeColor', 'white');
hold on;
h2 = semilogy(snr_dB, ber_simo_plot, '-', 'Color', colors(2,:), ...
    'LineWidth', lineWidths(2), 'Marker', markers{2}, 'MarkerSize', 10, ...
    'MarkerFaceColor', colors(2,:), 'MarkerEdgeColor', 'white');
h3 = semilogy(snr_dB, ber_miso_plot, '-', 'Color', colors(3,:), ...
    'LineWidth', lineWidths(3), 'Marker', markers{3}, 'MarkerSize', 10, ...
    'MarkerFaceColor', colors(3,:), 'MarkerEdgeColor', 'white');
h4 = semilogy(snr_dB, ber_mimo_plot, '-', 'Color', colors(4,:), ...
    'LineWidth', lineWidths(4), 'Marker', markers{4}, 'MarkerSize', 10, ...
    'MarkerFaceColor', colors(4,:), 'MarkerEdgeColor', 'white');

% Add theoretical BER curve (BPSK over AWGN)
snr_linear = 10.^(snr_dB/10);
ber_theory = 0.5 * erfc(sqrt(snr_linear));
h5 = semilogy(snr_dB, ber_theory, '--', 'Color', colors(5,:), ...
    'LineWidth', lineWidths(5));

% Add target BER reference line (1e-3)
target_ber = 1e-3;
line(xlim, [target_ber target_ber], 'Color', [0.7 0.2 0.2], ...
    'LineStyle', '-.', 'LineWidth', 1.5);
text(snr_dB(end)-0.5, target_ber*1.8, sprintf('Target BER = 10^{-3}'), ...
    'FontSize', 11, 'Color', [0.7 0.2 0.2], 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right');

% === Add key annotations ===
% Calculate SNR required to achieve target BER
snr_siso_target = interp_snr_for_ber(snr_dB, ber_siso, target_ber);
snr_simo_target = interp_snr_for_ber(snr_dB, ber_simo, target_ber);
snr_miso_target = interp_snr_for_ber(snr_dB, ber_miso, target_ber);
snr_mimo_target = interp_snr_for_ber(snr_dB, ber_mimo, target_ber);

% Annotate gain (with arrow and text box)
if ~isnan(snr_siso_target) && ~isnan(snr_mimo_target)
    gain_mimo = snr_siso_target - snr_mimo_target;
    if gain_mimo > 0
        % Draw gain annotation area
        fill([snr_mimo_target, snr_siso_target, snr_siso_target, snr_mimo_target], ...
             [target_ber*0.8, target_ber*0.8, target_ber*1.2, target_ber*1.2], ...
             [0.9 0.95 0.9], 'EdgeColor', 'none', 'FaceAlpha', 0.5);

        % MIMO gain text box
        text(mean([snr_mimo_target, snr_siso_target]), target_ber*0.15, ...
            sprintf('MIMO Gain\n%.1f dB', gain_mimo), ...
            'FontSize', 12, 'FontWeight', 'bold', 'Color', [0.2 0.5 0.2], ...
            'HorizontalAlignment', 'center', ...
            'BackgroundColor', [0.9 1 0.9], 'EdgeColor', [0.3 0.6 0.3], ...
            'Margin', 4);
    end
end

% Add labels at the end of each curve
text(snr_dB(end)+0.3, ber_siso_plot(end), 'SISO', 'FontSize', 10, ...
    'Color', colors(1,:), 'FontWeight', 'bold', 'VerticalAlignment', 'middle');
text(snr_dB(end)+0.3, ber_simo_plot(end), 'SIMO', 'FontSize', 10, ...
    'Color', colors(2,:), 'FontWeight', 'bold', 'VerticalAlignment', 'middle');
text(snr_dB(end)+0.3, ber_miso_plot(end), 'MISO', 'FontSize', 10, ...
    'Color', colors(3,:), 'FontWeight', 'bold', 'VerticalAlignment', 'middle');
text(snr_dB(end)+0.3, ber_mimo_plot(end), 'MIMO', 'FontSize', 10, ...
    'Color', colors(4,:), 'FontWeight', 'bold', 'VerticalAlignment', 'middle');

% === Chart style settings ===
grid on;
ax = gca;
ax.GridAlpha = 0.3;
ax.GridLineStyle = '-';
ax.MinorGridLineStyle = ':';
ax.MinorGridAlpha = 0.15;
ax.XMinorGrid = 'on';
ax.YMinorGrid = 'on';
ax.LineWidth = 1.2;
ax.FontSize = 12;
ax.FontName = 'Arial';
ax.Box = 'on';

xlabel('E_b/N_0 (dB)', 'FontSize', 14, 'FontWeight', 'bold');
ylabel('Bit Error Rate (BER)', 'FontSize', 14, 'FontWeight', 'bold');
title({'{\bf\fontsize{16}Uncoded System: Antenna Configuration Comparison}'; ...
       '\fontsize{11}Spatial Diversity Gain Analysis | AWGN Channel | BPSK'}, ...
       'Interpreter', 'tex');

% Professional legend
lgd = legend([h1, h2, h3, h4, h5], ...
    {'SISO (1\times1)', 'SIMO (1\times2) MRC', 'MISO (2\times1) Alamouti', ...
     'MIMO (2\times2) Alamouti', 'Theory (BPSK/AWGN)'}, ...
    'Location', 'southwest', 'FontSize', 11);
lgd.Box = 'on';
lgd.EdgeColor = [0.5 0.5 0.5];

ylim([min_ber 1]);
xlim([snr_dB(1) snr_dB(end)+1.5]);

% === Add key findings text box ===
annotation(fig, 'textbox', [0.55 0.70 0.38 0.20], ...
    'String', {'\bfKey Findings:', ...
               '   SIMO Rx diversity: ~3dB gain', ...
               '   MISO Tx diversity: power gain', ...
               '   MIMO combined: best performance', ...
               '   Rayleigh: gains more significant'}, ...
    'FontSize', 10, 'FontName', 'Arial', ...
    'BackgroundColor', [1 1 0.95], ...
    'EdgeColor', [0.6 0.5 0.2], ...
    'LineWidth', 1.5, ...
    'FitBoxToText', 'on', ...
    'Interpreter', 'tex');

% Save high-quality figure
print(fig, fullfile(resultsDir, 'antenna_config_uncoded_comparison.png'), '-dpng', '-r150');
savefig(fig, fullfile(resultsDir, 'antenna_config_uncoded_comparison.fig'));

%% ==================== 性能分析报告 ====================
fprintf('═══════════════════════════════════════════════════════════════════════\n');
fprintf('                        性能分析报告                                     \n');
fprintf('═══════════════════════════════════════════════════════════════════════\n\n');

% 计算达到目标BER所需的SNR
target_ber = 1e-3;
snr_target_siso = interp_snr_for_ber(snr_dB, ber_siso, target_ber);
snr_target_simo = interp_snr_for_ber(snr_dB, ber_simo, target_ber);
snr_target_miso = interp_snr_for_ber(snr_dB, ber_miso, target_ber);
snr_target_mimo = interp_snr_for_ber(snr_dB, ber_mimo, target_ber);

fprintf('┌─────────────────────────────────────────────────────────────────────┐\n');
fprintf('│                  达到 BER = %.0e 所需的SNR                           │\n', target_ber);
fprintf('├─────────────────────────────────────────────────────────────────────┤\n');
fprintf('│  配置                      │  SNR (dB)  │  相对SISO增益 (dB)         │\n');
fprintf('├─────────────────────────────────────────────────────────────────────┤\n');

if ~isnan(snr_target_siso)
    fprintf('│  SISO (1x1)                │   %5.1f    │       --  (基准)          │\n', snr_target_siso);
else
    fprintf('│  SISO (1x1)                │    >%d     │       --  (基准)          │\n', snr_dB(end));
end

if ~isnan(snr_target_simo) && ~isnan(snr_target_siso)
    gain_simo = snr_target_siso - snr_target_simo;
    fprintf('│  SIMO (1x2) MRC            │   %5.1f    │       +%.1f               │\n', snr_target_simo, gain_simo);
elseif ~isnan(snr_target_simo)
    fprintf('│  SIMO (1x2) MRC            │   %5.1f    │        --                 │\n', snr_target_simo);
end

if ~isnan(snr_target_miso) && ~isnan(snr_target_siso)
    gain_miso = snr_target_siso - snr_target_miso;
    fprintf('│  MISO (2x1) Alamouti       │   %5.1f    │       +%.1f               │\n', snr_target_miso, gain_miso);
elseif ~isnan(snr_target_miso)
    fprintf('│  MISO (2x1) Alamouti       │   %5.1f    │        --                 │\n', snr_target_miso);
end

if ~isnan(snr_target_mimo) && ~isnan(snr_target_siso)
    gain_mimo = snr_target_siso - snr_target_mimo;
    fprintf('│  MIMO (2x2) Alamouti       │   %5.1f    │       +%.1f               │\n', snr_target_mimo, gain_mimo);
elseif ~isnan(snr_target_mimo)
    fprintf('│  MIMO (2x2) Alamouti       │   %5.1f    │        --                 │\n', snr_target_mimo);
end

fprintf('└─────────────────────────────────────────────────────────────────────┘\n\n');

% 详细BER数据表
fprintf('┌─────────────────────────────────────────────────────────────────────┐\n');
fprintf('│                        详细BER数据表                                  │\n');
fprintf('├────────┬───────────┬───────────┬───────────┬───────────┤\n');
fprintf('│ SNR(dB)│   SISO    │   SIMO    │   MISO    │   MIMO    │\n');
fprintf('├────────┼───────────┼───────────┼───────────┼───────────┤\n');

for i = 1:num_snr
    fprintf('│  %4d  │ %.2e │ %.2e │ %.2e │ %.2e │\n', ...
        snr_dB(i), ber_siso(i), ber_simo(i), ber_miso(i), ber_mimo(i));
end
fprintf('└────────┴───────────┴───────────┴───────────┴───────────┘\n\n');

% 关键结论
fprintf('═══════════════════════════════════════════════════════════════════════\n');
fprintf('                           关键结论                                      \n');
fprintf('═══════════════════════════════════════════════════════════════════════\n');
fprintf('\n');
fprintf('  1. 空间分集增益分析:\n');
fprintf('     - SISO (1x1): 基准配置，无分集增益\n');
fprintf('     - SIMO (1x2): 接收分集，MRC合并独立噪声，约3dB增益\n');
fprintf('     - MISO (2x1): 发射分集(Alamouti)，在AWGN中增益有限\n');
fprintf('     - MIMO (2x2): 同时获得发射和接收分集增益\n');
fprintf('\n');
fprintf('  2. AWGN信道特性:\n');
fprintf('     - AWGN信道中h=1恒定，Alamouti分集增益有限\n');
fprintf('     - SIMO接收分集效果明显（合并独立噪声）\n');
fprintf('     - MISO发射分集在AWGN中主要提供功率增益\n');
fprintf('\n');
fprintf('  3. 瑞利信道对比:\n');
fprintf('     - 瑞利衰落信道中Alamouti展现真正分集优势\n');
fprintf('     - 详见 showcase_v2_features.m 中的瑞利信道仿真\n');
fprintf('\n');
fprintf('  4. 下一步:\n');
fprintf('     - 查看编码增益: run(''demos/compare_coding_schemes.m'')\n');
fprintf('     - 瑞利信道性能: run(''demos/showcase_v2_features.m'')\n');
fprintf('\n');
fprintf('═══════════════════════════════════════════════════════════════════════\n');

%% 辅助函数: 插值计算达到目标BER所需的SNR
function snr_target = interp_snr_for_ber(snr_dB, ber, target_ber)
    % 找到BER跨越目标值的区间
    if all(ber > target_ber)
        snr_target = NaN;  % 无法达到目标BER
        return;
    end
    if all(ber <= target_ber)
        snr_target = snr_dB(1);
        return;
    end

    % 对数插值
    log_ber = log10(max(ber, 1e-10));
    log_target = log10(target_ber);

    % 找到插值点
    idx = find(log_ber <= log_target, 1, 'first');
    if idx == 1
        snr_target = snr_dB(1);
    else
        % 线性插值
        snr_target = interp1(log_ber(idx-1:idx), snr_dB(idx-1:idx), log_target);
    end
end
