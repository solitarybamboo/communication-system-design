function ber = sim_simo_ofdm(totalBits, Nfft, cpLen, snr_dB)

bits = randi([0 1], totalBits, 1);
sym = bpsk_mod(bits);

% OFDM要求符号数能被Nfft整除，不足则补零
pad_num = mod(Nfft - mod(length(sym), Nfft), Nfft);
if pad_num > 0
    sym = [sym; ones(pad_num, 1)];
end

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
bits_hat = bits_hat(1:totalBits);  % 去除填充部分
ber = sum(bits ~= bits_hat) / totalBits;

end