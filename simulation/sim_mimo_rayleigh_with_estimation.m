function [ber, H_true, H_est] = sim_mimo_rayleigh_with_estimation(totalBits, Nfft, cpLen, snr_dB, est_method)
%SIM_MIMO_RAYLEIGH_WITH_ESTIMATION 2x2 MIMO Alamouti OFDM瑞利信道仿真（含信道估计）
%
% 语法:
%   ber = sim_mimo_rayleigh_with_estimation(totalBits, Nfft, cpLen, snr_dB, est_method)
%   [ber, H_true, H_est] = sim_mimo_rayleigh_with_estimation(totalBits, Nfft, cpLen, snr_dB, est_method)
%
% 描述:
%   在瑞利衰落信道下仿真2x2 MIMO Alamouti-OFDM系统
%   使用导频符号进行信道估计，然后用估计的CSI进行解码
%
% 输入:
%   totalBits  - 仿真比特总数
%   Nfft       - OFDM子载波数
%   cpLen      - 循环前缀长度
%   snr_dB     - 信噪比 (dB)
%   est_method - 信道估计方法: 'LS' 或 'MMSE' (默认: 'LS')
%
% 输出:
%   ber    - 误比特率
%   H_true - 真实信道矩阵 (可选)
%   H_est  - 估计信道矩阵 (可选)
%
% 信道估计:
%   - 使用正交导频序列
%   - 支持LS和MMSE两种估计方法
%   - 导频数量为Nfft/4（简化设计）
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 默认使用LS估计
if nargin < 5
    est_method = 'LS';
end

% 保存原始比特数
originalBits = totalBits;

% 确保偶数长度
if mod(totalBits, 2) ~= 0
    totalBits = totalBits + 1;
end

% 生成随机比特
bits = randi([0 1], totalBits, 1);

% BPSK调制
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

% Alamouti编码
[s1_tx, s2_tx] = alamouti_encode(sym);

% 两根发射天线均分功率
s1_tx = s1_tx / sqrt(2);
s2_tx = s2_tx / sqrt(2);

% === 导频设计 ===
% 使用正交导频序列
num_pilots = max(16, Nfft/4);  % 至少16个导频
tx_pilot = eye(2);
tx_pilot = repmat(tx_pilot, 1, num_pilots/2);

% 导频通过瑞利信道（单次实现）
H_pilot = (randn(2, 2) + 1j * randn(2, 2)) / sqrt(2);
rx_pilot = H_pilot * tx_pilot;

% 添加噪声
noise_power = 10^(-snr_dB/10);
noise = sqrt(noise_power/2) * (randn(size(rx_pilot)) + 1j * randn(size(rx_pilot)));
rx_pilot = rx_pilot + noise;

% 信道估计
if strcmpi(est_method, 'MMSE')
    H_est = channel_estimation(rx_pilot, tx_pilot, 'MMSE', snr_dB);
else
    H_est = channel_estimation(rx_pilot, tx_pilot, 'LS');
end

% OFDM调制
freq1 = reshape(s1_tx, Nfft, []);
freq2 = reshape(s2_tx, Nfft, []);

tx1 = ofdm_tx(freq1, Nfft, cpLen);
tx2 = ofdm_tx(freq2, Nfft, cpLen);

% 构造发送信号矩阵
tx = [tx1(:)'; tx2(:)'];

% 通过瑞利信道（使用相同的信道实现）
% 注意：实际系统中信道会随时间变化，这里简化处理
signal_length = size(tx, 2);
H_true = repmat(H_pilot, [1, 1, signal_length]);

% 信号通过信道
rx = zeros(2, signal_length);
for t = 1:signal_length
    rx(:, t) = H_true(:, :, t) * tx(:, t);
end

% 添加AWGN噪声
signal_power = mean(abs(rx(:)).^2);
noise_power_data = signal_power * 10^(-snr_dB/10);
noise_data = sqrt(noise_power_data/2) * (randn(2, signal_length) + 1j * randn(2, signal_length));
rx = rx + noise_data;

% OFDM解调
rx1 = rx(1, :)';
rx2 = rx(2, :)';

freq_rx1 = ofdm_rx(rx1, Nfft, cpLen);
freq_rx2 = ofdm_rx(rx2, Nfft, cpLen);

r1 = freq_rx1(:);
r2 = freq_rx2(:);

% 使用估计的信道系数进行解码
% 假设块衰落，所有符号使用相同的信道估计
h11 = repmat(H_est(1, 1), length(r1), 1);
h12 = repmat(H_est(1, 2), length(r1), 1);
h21 = repmat(H_est(2, 1), length(r1), 1);
h22 = repmat(H_est(2, 2), length(r1), 1);

% Alamouti解码
sym_hat = alamouti_decode_2rx_rayleigh(r1, r2, h11, h12, h21, h22);

% BPSK解调
bits_hat = bpsk_demod(sym_hat);

% 截取到原始长度
if length(bits_hat) < originalBits
    warning('sim_mimo_rayleigh_with_estimation:BitLengthMismatch', ...
        'bits_hat shorter than originalBits (%d < %d), truncating to match.', ...
        length(bits_hat), originalBits);
    originalBits = length(bits_hat);
end
bits_hat = bits_hat(1:originalBits);

% 计算BER
ber = sum(bits(1:originalBits) ~= bits_hat) / originalBits;

end
