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
ber_siso_plot = ber_siso;
ber_simo_plot = ber_simo;
ber_miso_plot = ber_miso;
ber_mimo_plot = ber_mimo;

% 将零值替换为极小值用于对数坐标绘图
min_ber = 1e-6;
ber_siso_plot(ber_siso_plot == 0) = min_ber;
ber_simo_plot(ber_simo_plot == 0) = min_ber;
ber_miso_plot(ber_miso_plot == 0) = min_ber;
ber_mimo_plot(ber_mimo_plot == 0) = min_ber;

%% 绘制BER曲线
figure('Position', [100 100 800 600], 'Name', '天线配置对比');

semilogy(snr_dB, ber_siso_plot, 'b-o', 'LineWidth', 1.5, 'MarkerSize', 6, ...
    'DisplayName', 'SISO (1\times1)');
hold on;
semilogy(snr_dB, ber_simo_plot, 'r-s', 'LineWidth', 1.5, 'MarkerSize', 6, ...
    'DisplayName', 'SIMO (1\times2)');
semilogy(snr_dB, ber_miso_plot, 'g-d', 'LineWidth', 1.5, 'MarkerSize', 6, ...
    'DisplayName', 'MISO (2\times1) Alamouti');
semilogy(snr_dB, ber_mimo_plot, 'm-^', 'LineWidth', 1.5, 'MarkerSize', 6, ...
    'DisplayName', 'MIMO (2\times2) Alamouti');

grid on;
xlabel('SNR (dB)', 'FontSize', 12);
ylabel('BER', 'FontSize', 12);
title('不同天线配置的BER性能对比 (AWGN信道)', 'FontSize', 14);
legend('Location', 'southwest', 'FontSize', 11);
ylim([min_ber 1]);
xlim([snr_dB(1) snr_dB(end)]);


%% 打印性能总结
fprintf('\n========================================\n');
fprintf('  性能总结\n');
fprintf('========================================\n');

% 打印SNR=4dB时的BER对比
idx = find(snr_dB == 4, 1);
if ~isempty(idx)
    fprintf('SNR=4dB时的BER:\n');
    fprintf('  SISO (1x1):          %.2e\n', ber_siso(idx));
    fprintf('  SIMO (1x2):          %.2e\n', ber_simo(idx));
    fprintf('  MISO (2x1) Alamouti: %.2e\n', ber_miso(idx));
    fprintf('  MIMO (2x2) Alamouti: %.2e\n', ber_mimo(idx));
end

fprintf('\n说明:\n');
fprintf('  在纯AWGN信道(h=1)中，Alamouti的分集增益有限\n');
fprintf('  因此 SISO ≈ MISO, SIMO ≈ MIMO\n');
fprintf('  SIMO/MIMO的增益来自接收端MRC合并独立噪声\n');
fprintf('========================================\n');

%% 保存结果
save('antenna_config_comparison.mat', 'snr_dB', ...
    'ber_siso', 'ber_simo', 'ber_miso', 'ber_mimo', ...
    'Nfft', 'cpLen', 'totalBits');
fprintf('\n结果已保存到 antenna_config_comparison.mat\n');