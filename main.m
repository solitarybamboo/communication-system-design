clc; clear; close all;

Nfft = 64;
cpLen = 16;
numOFDM = 5000;
snr_dB = -2:2:12;

infoBits = Nfft * numOFDM / 2;

ber_uncoded = zeros(size(snr_dB));
ber_coded_hard = zeros(size(snr_dB));
ber_coded_soft = zeros(size(snr_dB));

for i = 1:length(snr_dB)
    snr = snr_dB(i);

    ber_uncoded(i)    = sim_mimo_alamouti_ofdm(infoBits*2, Nfft, cpLen, snr);
    ber_coded_hard(i) = sim_mimo_alamouti_ofdm_coded_hard(infoBits, Nfft, cpLen, snr);
    ber_coded_soft(i) = sim_mimo_alamouti_ofdm_coded(infoBits, Nfft, cpLen, snr);

    fprintf('SNR=%2d dB, uncoded=%g, hard=%g, soft=%g\n', ...
        snr, ber_uncoded(i), ber_coded_hard(i), ber_coded_soft(i));
end

% 仅为避免0在对数图中不显示
ber_uncoded_plot = ber_uncoded;
ber_coded_hard_plot = ber_coded_hard;
ber_coded_soft_plot = ber_coded_soft;

ber_uncoded_plot(ber_uncoded_plot==0) = 1e-6;
ber_coded_hard_plot(ber_coded_hard_plot==0) = 1e-6;
ber_coded_soft_plot(ber_coded_soft_plot==0) = 1e-6;

figure;
semilogy(snr_dB, ber_uncoded_plot, '-o', 'LineWidth', 1.5); hold on;
semilogy(snr_dB, ber_coded_hard_plot, '-s', 'LineWidth', 1.5);
semilogy(snr_dB, ber_coded_soft_plot, '-^', 'LineWidth', 1.5);
grid on;
xlabel('SNR (dB)');
ylabel('BER');
legend('Uncoded 2x2 Alamouti OFDM', ...
       'Coded-Hard 2x2 Alamouti OFDM', ...
       'Coded-Soft 2x2 Alamouti OFDM');
title('BER Comparison');
ylim([1e-6 1e-1]);