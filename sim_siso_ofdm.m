function ber = sim_siso_ofdm(totalBits, Nfft, cpLen, snr_dB)

bits = randi([0 1], totalBits, 1);
sym = bpsk_mod(bits);

freq_sym = reshape(sym, Nfft, []);
tx = ofdm_tx(freq_sym, Nfft, cpLen);

% AWGN
rx = awgn(tx, snr_dB, 'measured');

freq_rx = ofdm_rx(rx, Nfft, cpLen);
sym_hat = freq_rx(:);

bits_hat = bpsk_demod(sym_hat);
ber = sum(bits ~= bits_hat) / totalBits;

end