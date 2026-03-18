function ber = sim_siso_ofdm(totalBits, Nfft, cpLen, snr_dB)

bits = randi([0 1], totalBits, 1);
sym = bpsk_mod(bits);

% OFDM要求符号数能被Nfft整除，不足则补零
pad_num = mod(Nfft - mod(length(sym), Nfft), Nfft);
if pad_num > 0
    sym = [sym; ones(pad_num, 1)];
end

freq_sym = reshape(sym, Nfft, []);
tx = ofdm_tx(freq_sym, Nfft, cpLen);

% AWGN
rx = awgn(tx, snr_dB, 'measured');

freq_rx = ofdm_rx(rx, Nfft, cpLen);
sym_hat = freq_rx(:);

bits_hat = bpsk_demod(sym_hat);
bits_hat = bits_hat(1:totalBits);  % 去除填充部分
ber = sum(bits ~= bits_hat) / totalBits;

end