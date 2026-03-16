clc; clear; close all;

% 参数
Nfft = 64;                  % 子载波数
cpLen = 16;                 % 循环前缀长度
numOFDM = 5000;              % OFDM符号数
snr_dB = -4:2:12;            % SNR范围

% 原始信息比特数
infoBits = Nfft * numOFDM / 2;  
% 这里 /2 是因为卷积码 1/2 编码后比特翻倍，方便后面凑长度

ber_uncoded = zeros(size(snr_dB));
ber_coded = zeros(size(snr_dB));

for i = 1:length(snr_dB)
    snr = snr_dB(i);

    ber_uncoded(i) = sim_mimo_alamouti_ofdm(infoBits*2, Nfft, cpLen, snr);
    ber_coded(i)   = sim_mimo_alamouti_ofdm_coded(infoBits, Nfft, cpLen, snr);

    fprintf('SNR = %2d dB finished\n', snr);
end

disp(ber_uncoded)
disp(ber_coded)

figure;
semilogy(snr_dB, ber_uncoded, '-o', 'LineWidth', 1.5); hold on;
semilogy(snr_dB, ber_coded, '-s', 'LineWidth', 1.5);
grid on;
xlabel('SNR (dB)');
ylabel('BER');
legend('Uncoded 2x2 Alamouti OFDM', 'Coded 2x2 Alamouti OFDM');
title('BER Comparison');