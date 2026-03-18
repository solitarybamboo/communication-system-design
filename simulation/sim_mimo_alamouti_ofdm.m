function ber = sim_mimo_alamouti_ofdm(totalBits, Nfft, cpLen, snr_dB)

% 保存原始比特数（用于最终BER计算）
originalBits = totalBits;

if mod(totalBits, 2) ~= 0
    totalBits = totalBits + 1;
end

bits = randi([0 1], totalBits, 1);
sym = bpsk_mod(bits);

% Alamouti要求偶数长度
if mod(length(sym), 2) ~= 0
    sym = [sym; 1];
end

% OFDM要求符号数能被Nfft整除
pad_num = mod(Nfft - mod(length(sym), Nfft), Nfft);
if pad_num > 0
    sym = [sym; ones(pad_num, 1)];
end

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
if length(bits_hat) < originalBits
    warning('sim_mimo_alamouti_ofdm:BitLengthMismatch', ...
        'bits_hat shorter than originalBits (%d < %d), truncating to match.', ...
        length(bits_hat), originalBits);
    originalBits = length(bits_hat);
end
bits_hat = bits_hat(1:originalBits);

ber = sum(bits(1:originalBits) ~= bits_hat) / originalBits;

end