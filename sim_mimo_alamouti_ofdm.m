function ber = sim_mimo_alamouti_ofdm(totalBits, Nfft, cpLen, snr_dB)

if mod(totalBits, 2) ~= 0
    totalBits = totalBits + 1;
end

bits = randi([0 1], totalBits, 1);
sym = bpsk_mod(bits);

[s1_tx, s2_tx] = alamouti_encode(sym);

% 两根发射天线各占一半功率
s1_tx = s1_tx / sqrt(2);
s2_tx = s2_tx / sqrt(2);

freq1 = reshape(s1_tx, Nfft, []);
freq2 = reshape(s2_tx, Nfft, []);

tx1 = ofdm_tx(freq1, Nfft, cpLen);
tx2 = ofdm_tx(freq2, Nfft, cpLen);

% 两个接收天线
rx1 = awgn(tx1 + tx2, snr_dB, 'measured');
rx2 = awgn(tx1 + tx2, snr_dB, 'measured');

freq_rx1 = ofdm_rx(rx1, Nfft, cpLen);
freq_rx2 = ofdm_rx(rx2, Nfft, cpLen);

r1 = freq_rx1(:);
r2 = freq_rx2(:);

sym_hat = alamouti_decode_2rx_awgn(r1, r2);

bits_hat = bpsk_demod(sym_hat);
bits_hat = bits_hat(1:length(bits));

ber = sum(bits ~= bits_hat) / length(bits);

end