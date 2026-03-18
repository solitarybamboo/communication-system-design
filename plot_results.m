%% plot_results.m — 仿真结果综合可视化
%
% 功能:
%   加载已保存的仿真结果(.mat文件)，生成多幅出版级图表：
%     图1 — 编码增益对比 (main_results.mat)
%     图2 — 天线配置对比 (antenna_config_comparison.mat)
%     图3 — 编码增益条形图
%     图4 — 综合性能总览（四子图）
%   所有图表自动保存至 results/ 目录。
%
% 使用方法:
%   run plot_results.m
%
% 前置条件:
%   先运行 main.m 和 compare_antenna_configs.m 生成 .mat 结果文件。

clc; close all;

%% 确保 results 目录存在
if ~exist('results', 'dir')
    mkdir('results');
end

%% --------------------------------------------------------
%  辅助函数：查找达到目标BER所需的SNR（线性插值）
%  --------------------------------------------------------
find_snr = @(ber_vec, snr_vec, ber_target) ...
    interp1(log10(max(ber_vec, 1e-8)), snr_vec, log10(ber_target), ...
            'linear', 'extrap');

%% ========================================================
%  图1 — 编码增益对比
%  ========================================================
mat1 = fullfile('results', 'main_results.mat');
if exist(mat1, 'file')
    d = load(mat1);
    snr_dB       = d.snr_dB;
    ber_uncoded  = d.ber_uncoded;
    ber_hard     = d.ber_coded_hard;
    ber_soft     = d.ber_coded_soft;
else
    warning('未找到 %s，跳过图1。请先运行 main.m。', mat1);
    snr_dB = []; ber_uncoded = []; ber_hard = []; ber_soft = [];
end

if ~isempty(snr_dB)
    min_ber    = 1e-6;
    snr_fine   = linspace(snr_dB(1), snr_dB(end), 300);
    ber_theory = 0.5 * erfc(sqrt(10.^(snr_fine/10)));

    fig1 = figure('Position', [50 50 800 600], 'Name', '图1: 编码增益对比');
    semilogy(snr_fine, ber_theory, 'k--', 'LineWidth', 1.2, ...
        'DisplayName', '理论 BPSK (AWGN)');
    hold on;
    semilogy(snr_dB, max(ber_uncoded, min_ber), 'b-o', ...
        'LineWidth', 1.5, 'MarkerSize', 6, ...
        'DisplayName', '未编码 2×2 Alamouti OFDM');
    semilogy(snr_dB, max(ber_hard, min_ber), 'r-s', ...
        'LineWidth', 1.5, 'MarkerSize', 6, ...
        'DisplayName', '硬判决 Viterbi 编码');
    semilogy(snr_dB, max(ber_soft, min_ber), 'm-^', ...
        'LineWidth', 1.5, 'MarkerSize', 6, ...
        'DisplayName', '软判决 Viterbi 编码');
    grid on;
    xlabel('SNR (dB)', 'FontSize', 12);
    ylabel('误比特率 (BER)', 'FontSize', 12);
    title('2×2 Alamouti OFDM 编码增益对比 (AWGN信道)', 'FontSize', 14);
    legend('Location', 'southwest', 'FontSize', 11);
    ylim([min_ber 1]); xlim([snr_dB(1) snr_dB(end)]);
    saveas(fig1, fullfile('results', 'fig1_coding_gain.png'));
    fprintf('图1 已保存至 results/fig1_coding_gain.png\n');
end

%% ========================================================
%  图2 — 天线配置对比
%  ========================================================
mat2 = fullfile('results', 'antenna_config_comparison.mat');
if exist(mat2, 'file')
    d2       = load(mat2);
    snr_dB2  = d2.snr_dB;
    ber_siso = d2.ber_siso;
    ber_simo = d2.ber_simo;
    ber_miso = d2.ber_miso;
    ber_mimo = d2.ber_mimo;
else
    warning('未找到 %s，跳过图2/3/4。请先运行 compare_antenna_configs.m。', mat2);
    snr_dB2 = [];
end

if ~isempty(snr_dB2)
    min_ber2   = 1e-6;
    snr_fine2  = linspace(snr_dB2(1), snr_dB2(end), 300);
    ber_th2    = 0.5 * erfc(sqrt(10.^(snr_fine2/10)));

    fig2 = figure('Position', [100 100 800 600], 'Name', '图2: 天线配置对比');
    semilogy(snr_fine2, ber_th2, 'k--', 'LineWidth', 1.2, ...
        'DisplayName', '理论 BPSK (AWGN)');
    hold on;
    semilogy(snr_dB2, max(ber_siso, min_ber2), 'b-o', ...
        'LineWidth', 1.5, 'MarkerSize', 6, 'DisplayName', 'SISO (1×1)');
    semilogy(snr_dB2, max(ber_simo, min_ber2), 'r-s', ...
        'LineWidth', 1.5, 'MarkerSize', 6, 'DisplayName', 'SIMO (1×2)');
    semilogy(snr_dB2, max(ber_miso, min_ber2), 'g-d', ...
        'LineWidth', 1.5, 'MarkerSize', 6, 'DisplayName', 'MISO (2×1) Alamouti');
    semilogy(snr_dB2, max(ber_mimo, min_ber2), 'm-^', ...
        'LineWidth', 1.5, 'MarkerSize', 6, 'DisplayName', 'MIMO (2×2) Alamouti');
    grid on;
    xlabel('SNR (dB)', 'FontSize', 12);
    ylabel('误比特率 (BER)', 'FontSize', 12);
    title('不同天线配置的BER性能对比 (AWGN信道)', 'FontSize', 14);
    legend('Location', 'southwest', 'FontSize', 11);
    ylim([min_ber2 1]); xlim([snr_dB2(1) snr_dB2(end)]);
    saveas(fig2, fullfile('results', 'fig2_antenna_comparison.png'));
    fprintf('图2 已保存至 results/fig2_antenna_comparison.png\n');

    %% ======================================================
    %  图3 — SNR增益条形图 (BER目标=1e-2，相对SISO)
    %  ======================================================
    ber_target = 1e-2;
    snr_ref  = find_snr(ber_siso, snr_dB2, ber_target);
    snr_simo = find_snr(ber_simo, snr_dB2, ber_target);
    snr_miso = find_snr(ber_miso, snr_dB2, ber_target);
    snr_mimo = find_snr(ber_mimo, snr_dB2, ber_target);

    gains      = [0, snr_ref - snr_simo, snr_ref - snr_miso, snr_ref - snr_mimo];
    cfg_labels = {'SISO (1×1)', 'SIMO (1×2)', 'MISO (2×1)', 'MIMO (2×2)'};

    fig3 = figure('Position', [150 150 700 450], 'Name', '图3: SNR增益条形图');
    bar_colors = [0.2 0.4 0.8; 0.9 0.3 0.3; 0.2 0.7 0.3; 0.7 0.2 0.8];
    b = bar(gains, 0.6);
    for k = 1:4
        b.FaceColor = 'flat';
        b.CData(k,:) = bar_colors(k,:);
    end
    set(gca, 'XTickLabel', cfg_labels, 'FontSize', 11);
    xlabel('天线配置', 'FontSize', 12);
    ylabel('SNR增益 (dB)', 'FontSize', 12);
    title(sprintf('相对SISO的SNR增益对比 (BER目标=%.0e)', ber_target), 'FontSize', 14);
    grid on; grid minor;
    % 在柱顶标注数值
    for k = 1:4
        text(k, gains(k) + 0.05, sprintf('+%.2f dB', gains(k)), ...
            'HorizontalAlignment', 'center', 'FontSize', 10);
    end
    ylim([min(gains)-0.5, max(gains)+0.8]);
    saveas(fig3, fullfile('results', 'fig3_snr_gain_bar.png'));
    fprintf('图3 已保存至 results/fig3_snr_gain_bar.png\n');

    %% ======================================================
    %  图4 — 综合性能总览（四子图）
    %  ======================================================
    fig4 = figure('Position', [200 200 1100 800], 'Name', '图4: 综合性能总览');

    % --- 子图1: 天线配置BER曲线 ---
    subplot(2,2,1);
    semilogy(snr_fine2, ber_th2, 'k--', 'LineWidth', 1);
    hold on;
    semilogy(snr_dB2, max(ber_siso, min_ber2), 'b-o', 'LineWidth', 1.5, 'MarkerSize', 5);
    semilogy(snr_dB2, max(ber_simo, min_ber2), 'r-s', 'LineWidth', 1.5, 'MarkerSize', 5);
    semilogy(snr_dB2, max(ber_miso, min_ber2), 'g-d', 'LineWidth', 1.5, 'MarkerSize', 5);
    semilogy(snr_dB2, max(ber_mimo, min_ber2), 'm-^', 'LineWidth', 1.5, 'MarkerSize', 5);
    grid on;
    xlabel('SNR (dB)', 'FontSize', 10);
    ylabel('BER', 'FontSize', 10);
    title('天线配置BER对比', 'FontSize', 11);
    legend('理论BPSK','SISO','SIMO','MISO','MIMO', ...
        'Location','southwest','FontSize',8);
    ylim([min_ber2 1]);

    % --- 子图2: SNR增益条形图 ---
    subplot(2,2,2);
    b2 = bar(gains, 0.6);
    b2.FaceColor = 'flat';
    for k = 1:4
        b2.CData(k,:) = bar_colors(k,:);
    end
    set(gca, 'XTickLabel', cfg_labels, 'FontSize', 9);
    xlabel('天线配置', 'FontSize', 10);
    ylabel('SNR增益 (dB)', 'FontSize', 10);
    title(sprintf('SNR增益 (BER=%.0e)', ber_target), 'FontSize', 11);
    grid on;
    for k = 1:4
        text(k, gains(k) + 0.05, sprintf('+%.2f', gains(k)), ...
            'HorizontalAlignment', 'center', 'FontSize', 9);
    end
    ylim([min(gains)-0.5, max(gains)+0.8]);

    % --- 子图3: 编码增益BER曲线 (若数据存在) ---
    subplot(2,2,3);
    if ~isempty(snr_dB)
        semilogy(snr_fine, ber_theory, 'k--', 'LineWidth', 1);
        hold on;
        semilogy(snr_dB, max(ber_uncoded, min_ber), 'b-o', ...
            'LineWidth', 1.5, 'MarkerSize', 5);
        semilogy(snr_dB, max(ber_hard, min_ber), 'r-s', ...
            'LineWidth', 1.5, 'MarkerSize', 5);
        semilogy(snr_dB, max(ber_soft, min_ber), 'm-^', ...
            'LineWidth', 1.5, 'MarkerSize', 5);
        grid on;
        xlabel('SNR (dB)', 'FontSize', 10);
        ylabel('BER', 'FontSize', 10);
        title('编码增益对比 (2×2 MIMO)', 'FontSize', 11);
        legend('理论BPSK','未编码','硬判决','软判决', ...
            'Location','southwest','FontSize',8);
        ylim([min_ber 1]);
    else
        text(0.5, 0.5, {'数据不可用', '请先运行 main.m'}, ...
            'Units','normalized','HorizontalAlignment','center', ...
            'FontSize', 12);
        axis off;
    end

    % --- 子图4: 编码增益条形图 (若数据存在) ---
    subplot(2,2,4);
    if ~isempty(snr_dB)
        ber_tgt2   = 1e-2;
        snr_unc  = find_snr(ber_uncoded, snr_dB, ber_tgt2);
        snr_hd   = find_snr(ber_hard,    snr_dB, ber_tgt2);
        snr_sd   = find_snr(ber_soft,    snr_dB, ber_tgt2);
        gains2   = [0, snr_unc - snr_hd, snr_unc - snr_sd];
        clabels2 = {'未编码','硬判决','软判决'};
        cols2    = [0.2 0.4 0.8; 0.9 0.3 0.3; 0.7 0.2 0.8];
        b3 = bar(gains2, 0.6);
        b3.FaceColor = 'flat';
        for k = 1:3
            b3.CData(k,:) = cols2(k,:);
        end
        set(gca, 'XTickLabel', clabels2, 'FontSize', 9);
        xlabel('编码方案', 'FontSize', 10);
        ylabel('SNR增益 (dB)', 'FontSize', 10);
        title(sprintf('编码SNR增益 (BER=%.0e)', ber_tgt2), 'FontSize', 11);
        grid on;
        for k = 1:3
            text(k, gains2(k) + 0.05, sprintf('+%.2f', gains2(k)), ...
                'HorizontalAlignment', 'center', 'FontSize', 9);
        end
        ylim([min(gains2)-0.5, max(gains2)+0.8]);
    else
        text(0.5, 0.5, {'数据不可用', '请先运行 main.m'}, ...
            'Units','normalized','HorizontalAlignment','center', ...
            'FontSize', 12);
        axis off;
    end

    sgtitle('通信系统仿真综合性能总览', 'FontSize', 15, 'FontWeight', 'bold');
    saveas(fig4, fullfile('results', 'fig4_overview.png'));
    fprintf('图4 已保存至 results/fig4_overview.png\n');
end

%% ========================================================
%  打印文字版性能汇总表
%  ========================================================
fprintf('\n');
fprintf('╔══════════════════════════════════════════════════════╗\n');
fprintf('║         通信系统仿真结果汇总                         ║\n');
fprintf('╠══════════════════════════════════════════════════════╣\n');

if ~isempty(snr_dB2)
    fprintf('║  天线配置对比 (AWGN信道, BPSK-OFDM)                 ║\n');
    fprintf('║  BER目标=1e-2时各配置所需SNR及相对SISO的增益:        ║\n');
    fprintf('║  %-14s  需要SNR    相对SISO增益                ║\n', '配置');
    fprintf('║  %-14s  %-8s   %-8s                        ║\n', ...
        repmat('-',1,14), repmat('-',1,8), repmat('-',1,8));
    configs_all = {'SISO (1×1)', 'SIMO (1×2)', 'MISO (2×1)', 'MIMO (2×2)'};
    snrs_all    = [snr_ref, snr_simo, snr_miso, snr_mimo];
    for k = 1:4
        fprintf('║  %-14s  %5.2f dB    %+6.2f dB                      ║\n', ...
            configs_all{k}, snrs_all(k), gains(k));
    end
    fprintf('╠══════════════════════════════════════════════════════╣\n');
end

if ~isempty(snr_dB)
    ber_tgt3 = 1e-2;
    snr_unc3 = find_snr(ber_uncoded, snr_dB, ber_tgt3);
    snr_hd3  = find_snr(ber_hard,    snr_dB, ber_tgt3);
    snr_sd3  = find_snr(ber_soft,    snr_dB, ber_tgt3);
    fprintf('║  编码增益对比 (2×2 Alamouti OFDM, BER目标=1e-2)      ║\n');
    fprintf('║  未编码:   %5.2f dB  (基准)                           ║\n', snr_unc3);
    fprintf('║  硬判决:   %5.2f dB  (增益 %+.2f dB)                  ║\n', ...
        snr_hd3, snr_unc3 - snr_hd3);
    fprintf('║  软判决:   %5.2f dB  (增益 %+.2f dB)                  ║\n', ...
        snr_sd3, snr_unc3 - snr_sd3);
    fprintf('╠══════════════════════════════════════════════════════╣\n');
end

fprintf('║  仿真图像已保存至 results/ 目录                      ║\n');
fprintf('╚══════════════════════════════════════════════════════╝\n');
