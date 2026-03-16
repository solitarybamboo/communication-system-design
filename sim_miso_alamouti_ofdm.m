function ber = sim_miso_alamouti_ofdm(totalBits, Nfft, cpLen, snr_dB)

% 保证符号数为偶数
if mod(totalBits, 2) ~= 0
    totalBits = totalBits + 1;
end

bits = randi([0 1], totalBits, 1);
sym = bpsk_mod(bits);

% Alamouti 编码
[s1_tx, s2_tx] = alamouti_encode(sym);

% 功率归一化，每根天线一半功率
s1_tx = s1_tx / sqrt(2);
s2_tx = s2_tx / sqrt(2);

% 变成 OFDM 频域矩阵
freq1 = reshape(s1_tx, Nfft, []);
freq2 = reshape(s2_tx, Nfft, []);

tx1 = ofdm_tx(freq1, Nfft, cpLen);
tx2 = ofdm_tx(freq2, Nfft, cpLen);

% 单接收天线，AWGN信道，h1=h2=1
rx = tx1 + tx2;
rx = awgn(rx, snr_dB, 'measured');

freq_rx = ofdm_rx(rx, Nfft, cpLen);
r = freq_rx(:);

sym_hat = alamouti_decode_awgn(r);

bits_hat = bpsk_demod(sym_hat);
bits_hat = bits_hat(1:length(bits));

ber = sum(bits ~= bits_hat) / length(bits);

end