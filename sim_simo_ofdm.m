function ber = sim_simo_ofdm(totalBits, Nfft, cpLen, snr_dB)

bits = randi([0 1], totalBits, 1);
sym = bpsk_mod(bits);

freq_sym = reshape(sym, Nfft, []);
tx = ofdm_tx(freq_sym, Nfft, cpLen);

% 两个接收支路
rx1 = awgn(tx, snr_dB, 'measured');
rx2 = awgn(tx, snr_dB, 'measured');

freq_rx1 = ofdm_rx(rx1, Nfft, cpLen);
freq_rx2 = ofdm_rx(rx2, Nfft, cpLen);

% 合并
freq_comb = (freq_rx1 + freq_rx2) / 2;

sym_hat = freq_comb(:);
bits_hat = bpsk_demod(sym_hat);
ber = sum(bits ~= bits_hat) / totalBits;

end