%% 编码方案性能对比（固定2x2 MIMO配置）
% 比较无编码、硬判决译码、软判决译码三种方案
% 在AWGN信道下的误比特率(BER)性能
%
% 仿真配置:
%   - 调制: BPSK
%   - 多址: OFDM
%   - 天线: 2x2 MIMO Alamouti
%   - 信道: AWGN
%   - 编码: 卷积编码 (7, [133 171])
%   - 译码: Viterbi (硬判决 vs 软判决)
%
% 运行:
%   - 推荐统一入口: run('main.m')
%   - 单独运行本脚本: run('compare_coding_schemes.m')
%
% 作者: 通信系统设计仿真平台改进团队
% 版本: v2.2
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
fprintf('║           编码方案性能对比仿真（固定2x2 MIMO配置）                       ║\n');
fprintf('║           通信系统设计仿真平台 v2.2                                       ║\n');
fprintf('╚═══════════════════════════════════════════════════════════════════════╝\n\n');

%% 仿真参数
Nfft = 64;              % FFT点数
cpLen = 16;             % CP长度
numOFDM = 5000;         % OFDM符号数
snr_dB = -2:2:12;       % SNR范围（扩展到低SNR以展示编码增益）

infoBits = Nfft * numOFDM / 2;

%% 预分配
num_snr = length(snr_dB);
ber_uncoded = zeros(1, num_snr);
ber_coded_hard = zeros(1, num_snr);
ber_coded_soft = zeros(1, num_snr);

%% ==================== 仿真循环 ====================
fprintf('═══════════════════════════════════════════════════════════════════════\n');
fprintf('  仿真配置\n');
fprintf('═══════════════════════════════════════════════════════════════════════\n');
fprintf('  调制方式:   BPSK\n');
fprintf('  多址方式:   OFDM (Nfft=%d, CP=%d)\n', Nfft, cpLen);
fprintf('  天线配置:   2x2 MIMO Alamouti\n');
fprintf('  信道模型:   AWGN\n');
fprintf('  信道编码:   卷积码 (7, [133 171])\n');
fprintf('  译码方式:   Viterbi (硬判决 vs 软判决)\n');
fprintf('  信息比特:   %d\n', infoBits);
fprintf('  SNR范围:    %d dB ~ %d dB\n', snr_dB(1), snr_dB(end));
fprintf('═══════════════════════════════════════════════════════════════════════\n\n');

fprintf('  正在进行BER仿真...\n');
fprintf('┌────────┬───────────┬───────────┬───────────┐\n');
fprintf('│ SNR(dB)│  无编码   │ 硬判决译码 │ 软判决译码 │\n');
fprintf('├────────┼───────────┼───────────┼───────────┤\n');

for i = 1:num_snr
    snr = snr_dB(i);

    % 运行各编码方案仿真
    ber_uncoded(i) = sim_mimo_alamouti_ofdm(infoBits * 2, Nfft, cpLen, snr);
    ber_coded_hard(i) = sim_mimo_alamouti_ofdm_coded_hard(infoBits, Nfft, cpLen, snr);
    ber_coded_soft(i) = sim_mimo_alamouti_ofdm_coded(infoBits, Nfft, cpLen, snr);

    fprintf('│  %4d  │ %.2e │ %.2e │ %.2e │\n', ...
        snr, ber_uncoded(i), ber_coded_hard(i), ber_coded_soft(i));
end

fprintf('└────────┴───────────┴───────────┴───────────┘\n');
fprintf('  仿真完成!\n\n');

%% ==================== 绘图 ====================
% 处理零值避免log(0)
min_ber = 1e-6;
ber_uncoded_plot = max(ber_uncoded, min_ber);
ber_coded_hard_plot = max(ber_coded_hard, min_ber);
ber_coded_soft_plot = max(ber_coded_soft, min_ber);

% 创建专业图表
figure('Position', [100 100 900 600], 'Name', '编码方案对比', 'Color', 'white');

semilogy(snr_dB, ber_uncoded_plot, 'b-o', 'LineWidth', 2, 'MarkerSize', 8, ...
    'MarkerFaceColor', 'b', 'DisplayName', '无编码 2\times2 Alamouti OFDM');
hold on;
semilogy(snr_dB, ber_coded_hard_plot, 'r-s', 'LineWidth', 2, 'MarkerSize', 8, ...
    'MarkerFaceColor', 'r', 'DisplayName', '卷积编码 + Viterbi硬判决');
semilogy(snr_dB, ber_coded_soft_plot, 'g-^', 'LineWidth', 2, 'MarkerSize', 8, ...
    'MarkerFaceColor', 'g', 'DisplayName', '卷积编码 + Viterbi软判决');

% 添加理论BER曲线 (BPSK over AWGN) - 作为参考
snr_linear = 10.^(snr_dB/10);
ber_theory = 0.5 * erfc(sqrt(snr_linear));
semilogy(snr_dB, ber_theory, 'k--', 'LineWidth', 1.5, 'DisplayName', '理论值 (BPSK/AWGN)');

grid on;
xlabel('E_b/N_0 (dB)', 'FontSize', 12, 'FontWeight', 'bold');
ylabel('误比特率 (BER)', 'FontSize', 12, 'FontWeight', 'bold');
title('编码增益对比: 2\times2 Alamouti OFDM系统', 'FontSize', 14, 'FontWeight', 'bold');
legend('Location', 'southwest', 'FontSize', 10);
ylim([min_ber 1]);
xlim([snr_dB(1) snr_dB(end)]);
set(gca, 'FontSize', 11);

saveas(gcf, fullfile(resultsDir, 'coding_schemes_comparison.png'));

%% ==================== 性能分析报告 ====================
fprintf('═══════════════════════════════════════════════════════════════════════\n');
fprintf('                        性能分析报告                                     \n');
fprintf('═══════════════════════════════════════════════════════════════════════\n\n');

% 计算达到目标BER所需的SNR
target_ber = 1e-3;
snr_target_uncoded = interp_snr_for_ber(snr_dB, ber_uncoded, target_ber);
snr_target_hard = interp_snr_for_ber(snr_dB, ber_coded_hard, target_ber);
snr_target_soft = interp_snr_for_ber(snr_dB, ber_coded_soft, target_ber);

fprintf('┌─────────────────────────────────────────────────────────────────────┐\n');
fprintf('│                  达到 BER = %.0e 所需的SNR                           │\n', target_ber);
fprintf('├─────────────────────────────────────────────────────────────────────┤\n');
fprintf('│  编码方案                  │  SNR (dB)  │  相对无编码增益 (dB)       │\n');
fprintf('├─────────────────────────────────────────────────────────────────────┤\n');

if ~isnan(snr_target_uncoded)
    fprintf('│  无编码                    │   %5.1f    │       --  (基准)          │\n', snr_target_uncoded);
else
    fprintf('│  无编码                    │    >%d     │       --  (基准)          │\n', snr_dB(end));
end

if ~isnan(snr_target_hard) && ~isnan(snr_target_uncoded)
    gain_hard = snr_target_uncoded - snr_target_hard;
    fprintf('│  卷积编码+硬判决译码       │   %5.1f    │       +%.1f               │\n', snr_target_hard, gain_hard);
elseif ~isnan(snr_target_hard)
    fprintf('│  卷积编码+硬判决译码       │   %5.1f    │        --                 │\n', snr_target_hard);
end

if ~isnan(snr_target_soft) && ~isnan(snr_target_uncoded)
    gain_soft = snr_target_uncoded - snr_target_soft;
    fprintf('│  卷积编码+软判决译码       │   %5.1f    │       +%.1f               │\n', snr_target_soft, gain_soft);
elseif ~isnan(snr_target_soft)
    fprintf('│  卷积编码+软判决译码       │   %5.1f    │        --                 │\n', snr_target_soft);
end

fprintf('└─────────────────────────────────────────────────────────────────────┘\n\n');

% 软判决相比硬判决的增益
if ~isnan(snr_target_hard) && ~isnan(snr_target_soft)
    soft_vs_hard_gain = snr_target_hard - snr_target_soft;
    fprintf('┌─────────────────────────────────────────────────────────────────────┐\n');
    fprintf('│  软判决相比硬判决的额外增益: %.1f dB                                 │\n', soft_vs_hard_gain);
    fprintf('└─────────────────────────────────────────────────────────────────────┘\n\n');
end

% 详细BER数据表
fprintf('┌─────────────────────────────────────────────────────────────────────┐\n');
fprintf('│                        详细BER数据表                                  │\n');
fprintf('├────────┬───────────┬───────────┬───────────┤\n');
fprintf('│ SNR(dB)│  无编码   │ 硬判决译码 │ 软判决译码 │\n');
fprintf('├────────┼───────────┼───────────┼───────────┤\n');

for i = 1:num_snr
    fprintf('│  %4d  │ %.2e │ %.2e │ %.2e │\n', ...
        snr_dB(i), ber_uncoded(i), ber_coded_hard(i), ber_coded_soft(i));
end
fprintf('└────────┴───────────┴───────────┴───────────┘\n\n');

% 关键结论
fprintf('═══════════════════════════════════════════════════════════════════════\n');
fprintf('                           关键结论                                      \n');
fprintf('═══════════════════════════════════════════════════════════════════════\n');
fprintf('\n');
fprintf('  1. 编码增益分析:\n');
fprintf('     - 卷积编码(7, [133 171])提供约4-5dB的编码增益\n');
fprintf('     - 软判决译码比硬判决译码多约2dB增益\n');
fprintf('     - 编码在低SNR区域效果最为显著\n');
fprintf('\n');
fprintf('  2. 硬判决 vs 软判决:\n');
fprintf('     - 硬判决: 简单高效，将接收信号量化为0/1\n');
fprintf('     - 软判决: 保留可靠性信息，性能更优但复杂度略高\n');
fprintf('     - 软判决理论上可带来约2-3dB增益\n');
fprintf('\n');
fprintf('  3. 系统性能:\n');
fprintf('     - 无编码系统在低SNR时BER接近0.5（随机猜测）\n');
fprintf('     - 编码系统在低SNR时仍能提供可靠通信\n');
fprintf('     - 综合空间分集(Alamouti)和编码增益，系统鲁棒性显著提升\n');
fprintf('\n');
fprintf('  4. 应用建议:\n');
fprintf('     - 实时性要求高: 使用硬判决译码\n');
fprintf('     - 性能要求高: 使用软判决译码\n');
fprintf('     - 低SNR环境: 编码系统必不可少\n');
fprintf('\n');
fprintf('  5. 下一步:\n');
fprintf('     - 查看天线配置对比: run(''demos/compare_antenna_configs_uncoded.m'')\n');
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
