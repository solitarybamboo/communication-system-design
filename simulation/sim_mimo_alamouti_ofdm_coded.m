function ber = sim_mimo_alamouti_ofdm_coded(infoBitsLen, Nfft, cpLen, snr_dB)

trellis = poly2trellis(7, [133 171]);
tblen = 35;          % 回溯长度
nsoft = 3;           % 软判决量化位数，3位即0~7

% 原始比特
bits = randi([0 1], infoBitsLen, 1);

% 卷积编码
coded_bits = convenc(bits, trellis);

% BPSK调制
sym = bpsk_mod(coded_bits);

% Alamouti要求偶数长度
if mod(length(sym), 2) ~= 0
    sym = [sym; 1];
    coded_bits = [coded_bits; 1];
end

% OFDM要求整除Nfft
pad_num = mod(Nfft - mod(length(sym), Nfft), Nfft);
if pad_num > 0
    sym = [sym; ones(pad_num,1)];
    coded_bits = [coded_bits; ones(pad_num,1)];
end

% Alamouti编码
[s1_tx, s2_tx] = alamouti_encode(sym);

% 两根发射天线均分功率
s1_tx = s1_tx / sqrt(2);
s2_tx = s2_tx / sqrt(2);

% OFDM发送
freq1 = reshape(s1_tx, Nfft, []);
freq2 = reshape(s2_tx, Nfft, []);

tx1 = ofdm_tx(freq1, Nfft, cpLen);
tx2 = ofdm_tx(freq2, Nfft, cpLen);

% 两个接收天线
rx1 = awgn(tx1 + tx2, snr_dB, 'measured');
rx2 = awgn(tx1 + tx2, snr_dB, 'measured');

% OFDM接收
freq_rx1 = ofdm_rx(rx1, Nfft, cpLen);
freq_rx2 = ofdm_rx(rx2, Nfft, cpLen);

r1 = freq_rx1(:);
r2 = freq_rx2(:);

% Alamouti解码
sym_hat = alamouti_decode_2rx_awgn(r1, r2);

% 去掉补零前对应长度
if length(sym_hat) < length(coded_bits)
    warning('sim_mimo_alamouti_ofdm_coded:LengthMismatch', ...
        'sym_hat shorter than coded_bits (%d < %d), truncating to match.', ...
        length(sym_hat), length(coded_bits));
    coded_bits = coded_bits(1:length(sym_hat));
end
sym_hat = sym_hat(1:length(coded_bits));

% 软判决量化
soft_bits = soft_metric_quantize(real(sym_hat), nsoft);

% Viterbi软判决译码
bits_hat = vitdec(soft_bits, trellis, tblen, 'trunc', 'soft', nsoft);

% 截取原始长度
if length(bits_hat) < length(bits)
    warning('sim_mimo_alamouti_ofdm_coded:BitLengthMismatch', ...
        'bits_hat shorter than bits (%d < %d), truncating to match.', ...
        length(bits_hat), length(bits));
    bits = bits(1:length(bits_hat));
end
bits_hat = bits_hat(1:length(bits));

% BER
ber = sum(bits ~= bits_hat) / length(bits);

end