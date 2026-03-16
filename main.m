clc; clear; close all;

% 参数
Nfft = 64;              % OFDM 子载波数
cpLen = 16;             % 循环前缀长度
numOFDM = 500;          % OFDM 符号数
snr_dB = 0:2:20;        % 信噪比范围

% 每个 OFDM 符号的比特数（BPSK）
bitsPerOFDM = Nfft;
totalBits = numOFDM * bitsPerOFDM;

ber_siso = zeros(size(snr_dB));
ber_simo = zeros(size(snr_dB));
ber_miso = zeros(size(snr_dB));
ber_mimo = zeros(size(snr_dB));

for i = 1:length(snr_dB)
    snr = snr_dB(i);

    ber_siso(i) = sim_siso_ofdm(totalBits, Nfft, cpLen, snr);
    ber_simo(i) = sim_simo_ofdm(totalBits, Nfft, cpLen, snr);
    ber_miso(i) = sim_miso_alamouti_ofdm(totalBits, Nfft, cpLen, snr);
    ber_mimo(i) = sim_mimo_alamouti_ofdm(totalBits, Nfft, cpLen, snr);

    fprintf('SNR = %2d dB finished\n', snr);
end

% 画图
figure;
semilogy(snr_dB, ber_siso, '-o', 'LineWidth', 1.5); hold on;
semilogy(snr_dB, ber_simo, '-s', 'LineWidth', 1.5);
semilogy(snr_dB, ber_miso, '-^', 'LineWidth', 1.5);
semilogy(snr_dB, ber_mimo, '-d', 'LineWidth', 1.5);
grid on;
xlabel('SNR (dB)');
ylabel('BER');
legend('SISO-OFDM', 'SIMO-OFDM', 'MISO-OFDM Alamouti', 'MIMO-OFDM Alamouti');
title('BER Performance Comparison');