function ber = sim_mimo_alamouti_ofdm_coded_hard(infoBitsLen, Nfft, cpLen, snr_dB)

trellis = poly2trellis(7, [133 171]);
tblen = 35;

bits = randi([0 1], infoBitsLen, 1);

coded_bits = convenc(bits, trellis);

sym = bpsk_mod(coded_bits);

if mod(length(sym), 2) ~= 0
    sym = [sym; 1];
    coded_bits = [coded_bits; 1];
end

pad_num = mod(Nfft - mod(length(sym), Nfft), Nfft);
if pad_num > 0
    sym = [sym; ones(pad_num,1)];
    coded_bits = [coded_bits; ones(pad_num,1)];
end

[s1_tx, s2_tx] = alamouti_encode(sym);

s1_tx = s1_tx / sqrt(2);
s2_tx = s2_tx / sqrt(2);

freq1 = reshape(s1_tx, Nfft, []);
freq2 = reshape(s2_tx, Nfft, []);

tx1 = ofdm_tx(freq1, Nfft, cpLen);
tx2 = ofdm_tx(freq2, Nfft, cpLen);

rx1 = awgn(tx1 + tx2, snr_dB, 'measured');
rx2 = awgn(tx1 + tx2, snr_dB, 'measured');

freq_rx1 = ofdm_rx(rx1, Nfft, cpLen);
freq_rx2 = ofdm_rx(rx2, Nfft, cpLen);

r1 = freq_rx1(:);
r2 = freq_rx2(:);

sym_hat = alamouti_decode_2rx_awgn(r1, r2);

coded_bits_hat = bpsk_demod(sym_hat);
if length(coded_bits_hat) < length(coded_bits)
    warning('sim_mimo_alamouti_ofdm_coded_hard:LengthMismatch', ...
        'coded_bits_hat shorter than coded_bits (%d < %d), truncating to match.', ...
        length(coded_bits_hat), length(coded_bits));
    coded_bits = coded_bits(1:length(coded_bits_hat));
end
coded_bits_hat = coded_bits_hat(1:length(coded_bits));

bits_hat = vitdec(coded_bits_hat, trellis, tblen, 'trunc', 'hard');
if length(bits_hat) < length(bits)
    warning('sim_mimo_alamouti_ofdm_coded_hard:BitLengthMismatch', ...
        'bits_hat shorter than bits (%d < %d), truncating to match.', ...
        length(bits_hat), length(bits));
    bits = bits(1:length(bits_hat));
end
bits_hat = bits_hat(1:length(bits));

ber = sum(bits ~= bits_hat) / length(bits);

end