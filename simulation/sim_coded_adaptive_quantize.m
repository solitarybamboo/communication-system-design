function ber = sim_coded_adaptive_quantize(infoBitsLen, Nfft, cpLen, snr_dB)
%SIM_CODED_ADAPTIVE_QUANTIZE Coded 2x2 MIMO Alamouti OFDM with adaptive soft quantization.

trellis = poly2trellis(7, [133 171]);
tblen = 35;
nsoft = 3;

bits = randi([0 1], infoBitsLen, 1);
coded_bits = convenc(bits, trellis);
sym = bpsk_mod(coded_bits);

% Pad symbol stream to OFDM grid
pad_num = mod(Nfft - mod(numel(sym), Nfft), Nfft);
if pad_num > 0
    sym = [sym; ones(pad_num, 1)];
    coded_bits = [coded_bits; ones(pad_num, 1)];
end
S = reshape(sym, Nfft, []);

% Need even number of OFDM symbols for Alamouti time pairing
if mod(size(S, 2), 2) ~= 0
    S = [S, ones(Nfft, 1)];
    coded_bits = [coded_bits; ones(Nfft, 1)];
end

num_ofdm_symbols = size(S, 2);
X1 = zeros(size(S));
X2 = zeros(size(S));
for m = 1:2:num_ofdm_symbols
    s1 = S(:, m);
    s2 = S(:, m+1);
    X1(:, m) = s1;
    X2(:, m) = s2;
    X1(:, m+1) = -conj(s2);
    X2(:, m+1) = conj(s1);
end

X1 = X1 / sqrt(2);
X2 = X2 / sqrt(2);

tx1 = ofdm_tx(X1, Nfft, cpLen);
tx2 = ofdm_tx(X2, Nfft, cpLen);

% AWGN channel with unit gains
rx1 = awgn(tx1 + tx2, snr_dB, 'measured');
rx2 = awgn(tx1 + tx2, snr_dB, 'measured');

Y1 = ofdm_rx(rx1, Nfft, cpLen);
Y2 = ofdm_rx(rx2, Nfft, cpLen);

S_hat = zeros(size(S));
denom = 4;
for m = 1:2:num_ofdm_symbols
    y11 = Y1(:, m);
    y12 = Y1(:, m+1);
    y21 = Y2(:, m);
    y22 = Y2(:, m+1);

    S_hat(:, m) = (y11 + conj(y12) + y21 + conj(y22)) / denom;
    S_hat(:, m+1) = (y11 - conj(y12) + y21 - conj(y22)) / denom;
end

sym_hat = S_hat(:);
if numel(sym_hat) < numel(coded_bits)
    warning('sim_coded_adaptive_quantize:LengthMismatch', ...
        'sym_hat shorter than coded_bits (%d < %d), truncating coded_bits.', ...
        numel(sym_hat), numel(coded_bits));
    coded_bits = coded_bits(1:numel(sym_hat));
end
sym_hat = sym_hat(1:numel(coded_bits));

soft_bits = soft_metric_quantize_adaptive(real(sym_hat), nsoft, snr_dB);
bits_hat = vitdec(soft_bits, trellis, tblen, 'trunc', 'soft', nsoft);

effectiveBits = min(numel(bits_hat), numel(bits));
if effectiveBits == 0
    ber = 1;
    warning('sim_coded_adaptive_quantize:NoBitsDetected', ...
        'No detected bits. Returning BER=1.');
    return;
end

bits_ref = bits(1:effectiveBits);
bits_det = bits_hat(1:effectiveBits);
ber = nnz(bits_ref(:) ~= bits_det(:)) / effectiveBits;

end

