%% 不同天线配置的BER性能对比
% 比较 SISO (1x1), SIMO (1x2), MISO (2x1), MIMO (2x2) 四种配置
% 在AWGN信道下的误比特率(BER)性能
%
% 仿真配置:
%   - 调制: BPSK
%   - 多址: OFDM
%   - 信道: AWGN
%   - 编码: 无
%   - MISO/MIMO: Alamouti空时编码
%
% 运行: run('compare_antenna_configs.m')

clc; clear; close all;

%% 初始化路径
init;

%% 仿真参数
Nfft = 64;              % FFT点数
cpLen = 16;             % CP长度
totalBits = 100000;     % 仿真比特数（增加以获得更精确的BER统计）
snr_dB = 0:2:12;        % SNR范围（降低上限避免BER=0）

%% 预分配
num_snr = length(snr_dB);
ber_siso = zeros(1, num_snr);
ber_simo = zeros(1, num_snr);
ber_miso = zeros(1, num_snr);
ber_mimo = zeros(1, num_snr);

%% 仿真循环
fprintf('========================================\n');
fprintf('  不同天线配置的BER性能仿真\n');
fprintf('========================================\n');
fprintf('总比特数: %d\n', totalBits);
fprintf('SNR范围: %d dB 到 %d dB\n', snr_dB(1), snr_dB(end));
fprintf('----------------------------------------\n');

for i = 1:num_snr
    snr = snr_dB(i);

    % 运行各配置仿真
    ber_siso(i) = sim_siso_ofdm(totalBits, Nfft, cpLen, snr);
    ber_simo(i) = sim_simo_ofdm(totalBits, Nfft, cpLen, snr);
    ber_miso(i) = sim_miso_alamouti_ofdm(totalBits, Nfft, cpLen, snr);
    ber_mimo(i) = sim_mimo_alamouti_ofdm(totalBits, Nfft, cpLen, snr);

    fprintf('SNR=%2d dB: SISO=%.2e, SIMO=%.2e, MISO=%.2e, MIMO=%.2e\n', ...
        snr, ber_siso(i), ber_simo(i), ber_miso(i), ber_mimo(i));
end

fprintf('----------------------------------------\n');
fprintf('仿真完成!\n');

%% 绘图 - 处理零值避免log(0)
min_ber = 1e-6;
ber_siso_plot = max(ber_siso, min_ber);
ber_simo_plot = max(ber_simo, min_ber);
ber_miso_plot = max(ber_miso, min_ber);
ber_mimo_plot = max(ber_mimo, min_ber);

%% 理论 BPSK BER 参考曲线 (AWGN信道)
snr_fine = linspace(snr_dB(1), snr_dB(end), 200);
ber_theory = 0.5 * erfc(sqrt(10.^(snr_fine/10)));

%% 绘制BER曲线
fig = figure('Position', [100 100 800 600], 'Name', '天线配置对比');

semilogy(snr_fine, ber_theory, 'k--', 'LineWidth', 1.2, ...
    'DisplayName', '理论 BPSK (AWGN)');
hold on;
semilogy(snr_dB, ber_siso_plot, 'b-o', 'LineWidth', 1.5, 'MarkerSize', 6, ...
    'DisplayName', 'SISO (1\times1)');
semilogy(snr_dB, ber_simo_plot, 'r-s', 'LineWidth', 1.5, 'MarkerSize', 6, ...
    'DisplayName', 'SIMO (1\times2)');
semilogy(snr_dB, ber_miso_plot, 'g-d', 'LineWidth', 1.5, 'MarkerSize', 6, ...
    'DisplayName', 'MISO (2\times1) Alamouti');
semilogy(snr_dB, ber_mimo_plot, 'm-^', 'LineWidth', 1.5, 'MarkerSize', 6, ...
    'DisplayName', 'MIMO (2\times2) Alamouti');

grid on;
xlabel('SNR (dB)', 'FontSize', 12);
ylabel('误比特率 (BER)', 'FontSize', 12);
title('不同天线配置的BER性能对比 (AWGN信道)', 'FontSize', 14);
legend('Location', 'southwest', 'FontSize', 11);
ylim([min_ber 1]);
xlim([snr_dB(1) snr_dB(end)]);


%% 打印性能总结
fprintf('\n========================================\n');
fprintf('  性能总结\n');
fprintf('========================================\n');

% 打印所有SNR点的BER对比表
fprintf('%-8s  %-12s  %-12s  %-12s  %-12s\n', ...
    'SNR(dB)', 'SISO 1×1', 'SIMO 1×2', 'MISO 2×1', 'MIMO 2×2');
fprintf('%s\n', repmat('-', 1, 62));
for i = 1:num_snr
    fprintf('%-8d  %-12.2e  %-12.2e  %-12.2e  %-12.2e\n', ...
        snr_dB(i), ber_siso(i), ber_simo(i), ber_miso(i), ber_mimo(i));
end
fprintf('%s\n', repmat('-', 1, 62));

% SNR增益分析: 达到 BER=1e-2 所需SNR对比
fprintf('\nSNR增益分析 (相对SISO，BER目标=1e-2):\n');
configs = {'SIMO 1×2', 'MISO 2×1', 'MIMO 2×2'};
ber_data = {ber_simo, ber_miso, ber_mimo};
snr_siso_at_target = interp1(log10(max(ber_siso, min_ber)), snr_dB, log10(1e-2), 'linear', 'extrap');
for k = 1:3
    snr_k = interp1(log10(max(ber_data{k}, min_ber)), snr_dB, log10(1e-2), 'linear', 'extrap');
    gain = snr_siso_at_target - snr_k;
    fprintf('  %-12s: 增益 ≈ %+.1f dB\n', configs{k}, gain);
end

fprintf('\n说明:\n');
fprintf('  在纯AWGN信道(h=1)中，Alamouti的分集增益有限\n');
fprintf('  因此 SISO ≈ MISO, SIMO ≈ MIMO\n');
fprintf('  SIMO/MIMO的增益来自接收端MRC合并独立噪声\n');
fprintf('========================================\n');

%% 保存结果
if ~exist('results', 'dir')
    mkdir('results');
end
saveas(fig, fullfile('results', 'antenna_config_comparison.png'));
fprintf('\n图像已保存至 results/antenna_config_comparison.png\n');

save(fullfile('results', 'antenna_config_comparison.mat'), 'snr_dB', ...
    'ber_siso', 'ber_simo', 'ber_miso', 'ber_mimo', ...
    'Nfft', 'cpLen', 'totalBits');
fprintf('数据已保存至 results/antenna_config_comparison.mat\n');