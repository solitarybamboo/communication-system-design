function ber = sim_mimo_alamouti_ofdm(totalBits, Nfft, cpLen, snr_dB)
%SIM_MIMO_ALAMOUTI_OFDM 2x2 MIMO Alamouti OFDM over AWGN channel.
%
% Notes:
%   - Alamouti coding is applied across OFDM symbols (time slots) per subcarrier.
%   - Flat AWGN model with unit channel gains for all links.

originalBits = totalBits;
if mod(totalBits, 2) ~= 0
    totalBits = totalBits + 1;
end

bits = randi([0 1], totalBits, 1);
sym = bpsk_mod(bits);

% Pad to OFDM grid
pad_num = mod(Nfft - mod(numel(sym), Nfft), Nfft);
if pad_num > 0
    sym = [sym; ones(pad_num, 1)];
end
S = reshape(sym, Nfft, []);

% Need even number of OFDM symbols for Alamouti time pairing
if mod(size(S, 2), 2) ~= 0
    S = [S, ones(Nfft, 1)];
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

% Per-antenna power normalization
X1 = X1 / sqrt(2);
X2 = X2 / sqrt(2);

tx1 = ofdm_tx(X1, Nfft, cpLen);
tx2 = ofdm_tx(X2, Nfft, cpLen);

% AWGN channel with unit gains on all links
rx1 = awgn(tx1 + tx2, snr_dB, 'measured');
rx2 = awgn(tx1 + tx2, snr_dB, 'measured');

Y1 = ofdm_rx(rx1, Nfft, cpLen);
Y2 = ofdm_rx(rx2, Nfft, cpLen);

S_hat = zeros(size(S));
denom = 4; % |h11|^2 + |h12|^2 + |h21|^2 + |h22|^2, with h_ij = 1
for m = 1:2:num_ofdm_symbols
    y11 = Y1(:, m);
    y12 = Y1(:, m+1);
    y21 = Y2(:, m);
    y22 = Y2(:, m+1);

    S_hat(:, m) = (y11 + conj(y12) + y21 + conj(y22)) / denom;
    S_hat(:, m+1) = (y11 - conj(y12) + y21 - conj(y22)) / denom;
end

bits_hat = bpsk_demod(S_hat(:));
effectiveBits = min(originalBits, numel(bits_hat));
if effectiveBits == 0
    ber = 1;
    warning('sim_mimo_alamouti_ofdm:NoBitsDetected', ...
        'No detected bits. Returning BER=1.');
    return;
end

bits_ref = bits(1:effectiveBits);
bits_det = bits_hat(1:effectiveBits);
ber = nnz(bits_ref(:) ~= bits_det(:)) / effectiveBits;

end

