clc; clear; close all;

Nfft = 64;
cpLen = 16;
numOFDM = 5000;
snr_dB = -2:2:12;

infoBits = Nfft * numOFDM / 2;

ber_uncoded = zeros(size(snr_dB));
ber_coded_hard = zeros(size(snr_dB));
ber_coded_soft = zeros(size(snr_dB));

fprintf('========================================\n');
fprintf('  2x2 Alamouti OFDM 编码性能对比仿真\n');
fprintf('========================================\n');
fprintf('参数: Nfft=%d, CP=%d, 信息比特数=%d\n', Nfft, cpLen, infoBits);
fprintf('SNR范围: %d dB 到 %d dB\n', snr_dB(1), snr_dB(end));
fprintf('----------------------------------------\n');

for i = 1:length(snr_dB)
    snr = snr_dB(i);

    ber_uncoded(i)    = sim_mimo_alamouti_ofdm(infoBits*2, Nfft, cpLen, snr);
    ber_coded_hard(i) = sim_mimo_alamouti_ofdm_coded_hard(infoBits, Nfft, cpLen, snr);
    ber_coded_soft(i) = sim_mimo_alamouti_ofdm_coded(infoBits, Nfft, cpLen, snr);

    fprintf('SNR=%2d dB | 未编码=%.2e | 硬判决=%.2e | 软判决=%.2e\n', ...
        snr, ber_uncoded(i), ber_coded_hard(i), ber_coded_soft(i));
end

fprintf('----------------------------------------\n');
fprintf('仿真完成!\n');

%% 仅为避免0在对数图中不显示
min_ber = 1e-6;
ber_uncoded_plot    = max(ber_uncoded,    min_ber);
ber_coded_hard_plot = max(ber_coded_hard, min_ber);
ber_coded_soft_plot = max(ber_coded_soft, min_ber);

%% 理论 BPSK BER 参考曲线 (AWGN信道)
snr_fine = linspace(snr_dB(1), snr_dB(end), 200);
ber_theory = 0.5 * erfc(sqrt(10.^(snr_fine/10)));

%% 绘制 BER 曲线
fig = figure('Position', [100 100 800 600], 'Name', '编码增益对比');

semilogy(snr_fine, ber_theory, 'k--', 'LineWidth', 1.2, ...
    'DisplayName', '理论 BPSK (AWGN)');
hold on;
semilogy(snr_dB, ber_uncoded_plot,    'b-o', 'LineWidth', 1.5, 'MarkerSize', 6, ...
    'DisplayName', '未编码 2×2 Alamouti OFDM');
semilogy(snr_dB, ber_coded_hard_plot, 'r-s', 'LineWidth', 1.5, 'MarkerSize', 6, ...
    'DisplayName', '硬判决 Viterbi 2×2 Alamouti OFDM');
semilogy(snr_dB, ber_coded_soft_plot, 'm-^', 'LineWidth', 1.5, 'MarkerSize', 6, ...
    'DisplayName', '软判决 Viterbi 2×2 Alamouti OFDM');

grid on;
xlabel('SNR (dB)', 'FontSize', 12);
ylabel('误比特率 (BER)', 'FontSize', 12);
title('2×2 Alamouti OFDM 编码性能对比 (AWGN信道)', 'FontSize', 14);
legend('Location', 'southwest', 'FontSize', 11);
ylim([min_ber 1]);
xlim([snr_dB(1) snr_dB(end)]);

%% 保存结果
% 确保 results 目录存在
if ~exist('results', 'dir')
    mkdir('results');
end
saveas(fig, fullfile('results', 'coding_gain_comparison.png'));
fprintf('\n图像已保存至 results/coding_gain_comparison.png\n');

save(fullfile('results', 'main_results.mat'), ...
    'snr_dB', 'ber_uncoded', 'ber_coded_hard', 'ber_coded_soft', ...
    'Nfft', 'cpLen', 'infoBits');
fprintf('数据已保存至 results/main_results.mat\n');

%% 打印性能总结
fprintf('\n========================================\n');
fprintf('  编码增益分析 (@ SNR=8dB)\n');
fprintf('========================================\n');
fprintf('%-30s  %s\n', '系统配置', '仿真BER @ SNR=8dB');
fprintf('%-30s  %s\n', repmat('-',1,30), repmat('-',1,20));
idx8 = find(snr_dB == 8, 1);
if ~isempty(idx8)
    fprintf('%-30s  %.2e\n', '未编码 2x2 Alamouti OFDM',    ber_uncoded(idx8));
    fprintf('%-30s  %.2e\n', '硬判决 Viterbi 编码',         ber_coded_hard(idx8));
    fprintf('%-30s  %.2e\n', '软判决 Viterbi 编码',         ber_coded_soft(idx8));
end
fprintf('========================================\n');