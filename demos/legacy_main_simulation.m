%% 原 main.m BER对比仿真（独立脚本）
% 保留最初main.m中的MIMO-Alamouti OFDM BER对比流程
%
% 对比项目:
%   1) Uncoded 2x2 Alamouti OFDM
%   2) Coded-Hard 2x2 Alamouti OFDM
%   3) Coded-Soft 2x2 Alamouti OFDM
%
% 运行:
%   - 推荐统一入口: run('main.m')
%   - 单独运行本脚本: run('legacy_main_simulation.m')

fprintf('Starting legacy_main_simulation...\n');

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



Nfft = 64;
cpLen = 16;
numOFDM = 5000;
snr_dB = -2:2:12;

infoBits = Nfft * numOFDM / 2;

ber_uncoded = zeros(size(snr_dB));
ber_coded_hard = zeros(size(snr_dB));
ber_coded_soft = zeros(size(snr_dB));

fprintf('2x2 Alamouti OFDM BER对比\n');
for i = 1:length(snr_dB)
    snr = snr_dB(i);

    ber_uncoded(i) = sim_mimo_alamouti_ofdm(infoBits * 2, Nfft, cpLen, snr);
    ber_coded_hard(i) = sim_mimo_alamouti_ofdm_coded_hard(infoBits, Nfft, cpLen, snr);
    ber_coded_soft(i) = sim_mimo_alamouti_ofdm_coded(infoBits, Nfft, cpLen, snr);

    fprintf('SNR=%2d dB, uncoded=%g, hard=%g, soft=%g\n', ...
        snr, ber_uncoded(i), ber_coded_hard(i), ber_coded_soft(i));
end

% 仅为避免0在对数图中不显示
ber_uncoded_plot = ber_uncoded;
ber_coded_hard_plot = ber_coded_hard;
ber_coded_soft_plot = ber_coded_soft;

ber_uncoded_plot(ber_uncoded_plot == 0) = 1e-6;
ber_coded_hard_plot(ber_coded_hard_plot == 0) = 1e-6;
ber_coded_soft_plot(ber_coded_soft_plot == 0) = 1e-6;

figure('Name', '原main BER对比', 'Color', 'white');
semilogy(snr_dB, ber_uncoded_plot, '-o', 'LineWidth', 1.5); hold on;
semilogy(snr_dB, ber_coded_hard_plot, '-s', 'LineWidth', 1.5);
semilogy(snr_dB, ber_coded_soft_plot, '-^', 'LineWidth', 1.5);
grid on;
xlabel('SNR (dB)');
ylabel('BER');
legend('Uncoded 2x2 Alamouti OFDM', ...
       'Coded-Hard 2x2 Alamouti OFDM', ...
       'Coded-Soft 2x2 Alamouti OFDM', ...
       'Location', 'southwest');
title('BER Comparison');
ylim([1e-6 1e-1]);


saveas(gcf, fullfile(resultsDir, 'legacy_main_ber_comparison.png'));


