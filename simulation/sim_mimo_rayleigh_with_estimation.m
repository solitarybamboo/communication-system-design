function [ber, H_true, H_est] = sim_mimo_rayleigh_with_estimation(totalBits, Nfft, cpLen, snr_dB, est_method)
%SIM_MIMO_RAYLEIGH_WITH_ESTIMATION 2x2 MIMO Alamouti OFDM with channel estimation.
%
% Notes:
%   - Block-fading model: one flat 2x2 channel matrix for one simulation run.
%   - Alamouti coding is applied across OFDM symbols (time slots) per subcarrier.
%   - Pilot and data use the same channel realization.
%   - est_method: 'LS' or 'MMSE' (default: 'LS').

if nargin < 5 || isempty(est_method)
    est_method = 'LS';
end
est_method = upper(string(est_method));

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

% One block-fading channel for full frame
H_block = (randn(2, 2) + 1j * randn(2, 2)) / sqrt(2);
signal_length = numel(tx1);
H_true = repmat(H_block, [1, 1, signal_length]);

% Pilot-based estimation
num_pilots = max(16, Nfft/4);
tx_pilot = repmat(eye(2), 1, num_pilots/2);
rx_pilot = H_block * tx_pilot;
pilot_noise_var = 10^(-snr_dB/10);
pilot_noise = sqrt(pilot_noise_var/2) * ...
    (randn(size(rx_pilot)) + 1j * randn(size(rx_pilot)));
rx_pilot = rx_pilot + pilot_noise;

switch est_method
    case "LS"
        H_est = channel_estimation(rx_pilot, tx_pilot, 'LS');
    case "MMSE"
        H_est = channel_estimation(rx_pilot, tx_pilot, 'MMSE', snr_dB);
    otherwise
        error('sim_mimo_rayleigh_with_estimation:InvalidMethod', ...
            'Unsupported est_method: %s (supported: LS, MMSE)', est_method);
end

% Data transmission through true channel
rx1_clean = H_block(1, 1) * tx1 + H_block(1, 2) * tx2;
rx2_clean = H_block(2, 1) * tx1 + H_block(2, 2) * tx2;

noise_power = 10^(-snr_dB/10);
noise1 = sqrt(noise_power/2) * (randn(size(rx1_clean)) + 1j * randn(size(rx1_clean)));
noise2 = sqrt(noise_power/2) * (randn(size(rx2_clean)) + 1j * randn(size(rx2_clean)));
rx1 = rx1_clean + noise1;
rx2 = rx2_clean + noise2;

Y1 = ofdm_rx(rx1, Nfft, cpLen);
Y2 = ofdm_rx(rx2, Nfft, cpLen);

S_hat = zeros(size(S));
denom = abs(H_est(1, 1))^2 + abs(H_est(1, 2))^2 + ...
        abs(H_est(2, 1))^2 + abs(H_est(2, 2))^2;
if denom < eps
    denom = eps;
end

for m = 1:2:num_ofdm_symbols
    y11 = Y1(:, m);
    y12 = Y1(:, m+1);
    y21 = Y2(:, m);
    y22 = Y2(:, m+1);

    S_hat(:, m) = (conj(H_est(1, 1)) * y11 + H_est(1, 2) * conj(y12) + ...
                   conj(H_est(2, 1)) * y21 + H_est(2, 2) * conj(y22)) / denom;

    S_hat(:, m+1) = (conj(H_est(1, 2)) * y11 - H_est(1, 1) * conj(y12) + ...
                     conj(H_est(2, 2)) * y21 - H_est(2, 1) * conj(y22)) / denom;
end

bits_hat = bpsk_demod(S_hat(:));
effectiveBits = min(originalBits, numel(bits_hat));
if effectiveBits == 0
    ber = 1;
    warning('sim_mimo_rayleigh_with_estimation:NoBitsDetected', ...
        'No detected bits. Returning BER=1.');
    return;
end

bits_ref = bits(1:effectiveBits);
bits_det = bits_hat(1:effectiveBits);
ber = nnz(bits_ref(:) ~= bits_det(:)) / effectiveBits;

end
