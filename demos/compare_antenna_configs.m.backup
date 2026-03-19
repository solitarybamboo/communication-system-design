%% 不同天线配置的BER性能对比
% 比较 SISO (1x1), SIMO (1x2), MISO (2x1), MIMO (2x2) 四种配置
% 在AWGN信道下的误比特率(BER)性能
%
% 仿真配置:
%   - 调制: BPSK
%   - 多址: OFDM
%   - 信道: AWGN
%   - 编码: 无 / 卷积编码(可选)
%   - MISO/MIMO: Alamouti空时编码
%
% 运行:
%   - 推荐统一入口: run('main.m')
%   - 单独运行本脚本: run('compare_antenna_configs.m')
%
% 作者: 通信系统设计仿真平台改进团队
% 版本: v2.0
% 日期: 2026-03-18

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
fprintf('║           MIMO-OFDM 天线配置性能对比仿真                                 ║\n');
fprintf('║           通信系统设计仿真平台 v2.0                                       ║\n');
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
ber_mimo_coded = zeros(1, num_snr);  % 编码MIMO

%% ==================== 仿真循环 ====================
fprintf('═══════════════════════════════════════════════════════════════════════\n');
fprintf('  仿真配置\n');
fprintf('═══════════════════════════════════════════════════════════════════════\n');
fprintf('  调制方式:   BPSK\n');
fprintf('  多址方式:   OFDM (Nfft=%d, CP=%d)\n', Nfft, cpLen);
fprintf('  信道模型:   AWGN\n');
fprintf('  空时编码:   Alamouti (MISO/MIMO)\n');
fprintf('  信道编码:   卷积码 (7, [133 171]) + Viterbi软判决译码\n');
fprintf('  总比特数:   %d\n', totalBits);
fprintf('  SNR范围:    %d dB ~ %d dB\n', snr_dB(1), snr_dB(end));
fprintf('═══════════════════════════════════════════════════════════════════════\n\n');

fprintf('  正在进行BER仿真...\n');
fprintf('┌────────┬───────────┬───────────┬───────────┬───────────┬───────────┐\n');
fprintf('│ SNR(dB)│   SISO    │   SIMO    │   MISO    │   MIMO    │ MIMO编码  │\n');
fprintf('│        │  (1x1)    │  (1x2)    │  (2x1)    │  (2x2)    │ (2x2+CC)  │\n');
fprintf('├────────┼───────────┼───────────┼───────────┼───────────┼───────────┤\n');

for i = 1:num_snr
    snr = snr_dB(i);

    % 运行各配置仿真
    ber_siso(i) = sim_siso_ofdm(totalBits, Nfft, cpLen, snr);
    ber_simo(i) = sim_simo_ofdm(totalBits, Nfft, cpLen, snr);
    ber_miso(i) = sim_miso_alamouti_ofdm(totalBits, Nfft, cpLen, snr);
    ber_mimo(i) = sim_mimo_alamouti_ofdm(totalBits, Nfft, cpLen, snr);
    ber_mimo_coded(i) = sim_mimo_alamouti_ofdm_coded(totalBits/2, Nfft, cpLen, snr);

    fprintf('│  %4d  │ %.2e │ %.2e │ %.2e │ %.2e │ %.2e │\n', ...
        snr, ber_siso(i), ber_simo(i), ber_miso(i), ber_mimo(i), ber_mimo_coded(i));
end

fprintf('└────────┴───────────┴───────────┴───────────┴───────────┴───────────┘\n');
fprintf('  仿真完成!\n\n');

%% ==================== 绘图 ====================
% 处理零值避免log(0)
min_ber = 1e-6;
ber_siso_plot = max(ber_siso, min_ber);
ber_simo_plot = max(ber_simo, min_ber);
ber_miso_plot = max(ber_miso, min_ber);
ber_mimo_plot = max(ber_mimo, min_ber);
ber_mimo_coded_plot = max(ber_mimo_coded, min_ber);

% 创建专业图表
figure('Position', [100 100 1200 500], 'Name', '天线配置对比', 'Color', 'white');

% ---------- 子图1: 无编码系统对比 ----------
subplot(1, 2, 1);
semilogy(snr_dB, ber_siso_plot, 'b-o', 'LineWidth', 2, 'MarkerSize', 8, ...
    'MarkerFaceColor', 'b', 'DisplayName', 'SISO (1\times1)');
hold on;
semilogy(snr_dB, ber_simo_plot, 'r-s', 'LineWidth', 2, 'MarkerSize', 8, ...
    'MarkerFaceColor', 'r', 'DisplayName', 'SIMO (1\times2) MRC');
semilogy(snr_dB, ber_miso_plot, 'g-d', 'LineWidth', 2, 'MarkerSize', 8, ...
    'MarkerFaceColor', 'g', 'DisplayName', 'MISO (2\times1) Alamouti');
semilogy(snr_dB, ber_mimo_plot, 'm-^', 'LineWidth', 2, 'MarkerSize', 8, ...
    'MarkerFaceColor', 'm', 'DisplayName', 'MIMO (2\times2) Alamouti');

% 添加理论BER曲线 (BPSK over AWGN)
snr_linear = 10.^(snr_dB/10);
ber_theory = 0.5 * erfc(sqrt(snr_linear));
semilogy(snr_dB, ber_theory, 'k--', 'LineWidth', 1.5, 'DisplayName', '理论值 (BPSK/AWGN)');

grid on;
xlabel('E_b/N_0 (dB)', 'FontSize', 12, 'FontWeight', 'bold');
ylabel('误比特率 (BER)', 'FontSize', 12, 'FontWeight', 'bold');
title('无编码系统: 天线配置对比', 'FontSize', 14, 'FontWeight', 'bold');
legend('Location', 'southwest', 'FontSize', 10);
ylim([min_ber 1]);
xlim([snr_dB(1) snr_dB(end)]);
set(gca, 'FontSize', 11);

% ---------- 子图2: 编码 vs 无编码对比 ----------
subplot(1, 2, 2);
semilogy(snr_dB, ber_siso_plot, 'b-o', 'LineWidth', 2, 'MarkerSize', 8, ...
    'MarkerFaceColor', 'b', 'DisplayName', 'SISO (无编码)');
hold on;
semilogy(snr_dB, ber_mimo_plot, 'm-^', 'LineWidth', 2, 'MarkerSize', 8, ...
    'MarkerFaceColor', 'm', 'DisplayName', 'MIMO 2\times2 (无编码)');
semilogy(snr_dB, ber_mimo_coded_plot, 'c-p', 'LineWidth', 2, 'MarkerSize', 10, ...
    'MarkerFaceColor', 'c', 'DisplayName', 'MIMO 2\times2 (卷积编码+Viterbi)');

grid on;
xlabel('E_b/N_0 (dB)', 'FontSize', 12, 'FontWeight', 'bold');
ylabel('误比特率 (BER)', 'FontSize', 12, 'FontWeight', 'bold');
title('编码增益: 卷积码+软判决Viterbi译码', 'FontSize', 14, 'FontWeight', 'bold');
legend('Location', 'southwest', 'FontSize', 10);
ylim([min_ber 1]);
xlim([snr_dB(1) snr_dB(end)]);
set(gca, 'FontSize', 11);

% 添加总标题
sgtitle('MIMO-OFDM系统BER性能分析 (AWGN信道)', 'FontSize', 16, 'FontWeight', 'bold');


saveas(gcf, fullfile(resultsDir, 'antenna_config_comparison.png'));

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
snr_target_coded = interp_snr_for_ber(snr_dB, ber_mimo_coded, target_ber);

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

if ~isnan(snr_target_coded) && ~isnan(snr_target_siso)
    gain_coded = snr_target_siso - snr_target_coded;
    fprintf('│  MIMO (2x2) + 卷积编码     │   %5.1f    │       +%.1f               │\n', snr_target_coded, gain_coded);
elseif ~isnan(snr_target_coded)
    fprintf('│  MIMO (2x2) + 卷积编码     │   %5.1f    │        --                 │\n', snr_target_coded);
end

fprintf('└─────────────────────────────────────────────────────────────────────┘\n\n');

% 详细BER数据表
fprintf('┌─────────────────────────────────────────────────────────────────────┐\n');
fprintf('│                        详细BER数据表                                  │\n');
fprintf('├────────┬───────────┬───────────┬───────────┬───────────┬───────────┤\n');
fprintf('│ SNR(dB)│   SISO    │   SIMO    │   MISO    │   MIMO    │ MIMO编码  │\n');
fprintf('├────────┼───────────┼───────────┼───────────┼───────────┼───────────┤\n');

for i = 1:num_snr
    fprintf('│  %4d  │ %.2e │ %.2e │ %.2e │ %.2e │ %.2e │\n', ...
        snr_dB(i), ber_siso(i), ber_simo(i), ber_miso(i), ber_mimo(i), ber_mimo_coded(i));
end
fprintf('└────────┴───────────┴───────────┴───────────┴───────────┴───────────┘\n\n');

% 关键结论
fprintf('═══════════════════════════════════════════════════════════════════════\n');
fprintf('                           关键结论                                      \n');
fprintf('═══════════════════════════════════════════════════════════════════════\n');
fprintf('\n');
fprintf('  1. 分集增益分析:\n');
fprintf('     - SIMO (1x2): 接收分集，MRC合并独立噪声，约3dB增益\n');
fprintf('     - MISO (2x1): 发射分集(Alamouti)，在AWGN中增益有限\n');
fprintf('     - MIMO (2x2): 同时获得发射和接收分集增益\n');
fprintf('\n');
fprintf('  2. 编码增益分析:\n');
fprintf('     - 卷积编码(7,[133,171]) + Viterbi软判决译码\n');
fprintf('     - 编码增益约4-5dB (BER=1e-3时)\n');
fprintf('     - 软判决比硬判决多约2dB增益\n');
fprintf('\n');
fprintf('  3. AWGN vs 瑞利信道:\n');
fprintf('     - AWGN信道中Alamouti分集增益有限(h=1恒定)\n');
fprintf('     - 瑞利衰落信道中Alamouti展现真正分集优势\n');
fprintf('     - 详见 showcase_v2_features.m 中的瑞利信道仿真\n');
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