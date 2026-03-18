function [rx, H] = rayleigh_channel(tx, snr_dB, num_rx, num_tx)
%RAYLEIGH_CHANNEL 瑞利衰落MIMO信道模拟
%
% 语法:
%   [rx, H] = rayleigh_channel(tx, snr_dB, num_rx, num_tx)
%
% 描述:
%   模拟平坦瑞利衰落MIMO信道，并添加AWGN噪声
%   信道系数服从复高斯分布，单位功率归一化
%
% 输入:
%   tx      - 发送信号矩阵 (num_tx × signal_length)
%   snr_dB  - 信噪比 (dB)
%   num_rx  - 接收天线数
%   num_tx  - 发送天线数
%
% 输出:
%   rx      - 接收信号矩阵 (num_rx × signal_length)
%   H       - 信道矩阵 (num_rx × num_tx × signal_length)
%            每个时刻的信道可能不同（快衰落）
%
% 信道模型:
%   rx(t) = H(t) * tx(t) + n(t)
%   其中 H(i,j,t) ~ CN(0, 1) (复高斯分布)
%        n(t) ~ CN(0, σ²I)   (AWGN噪声)
%
% 注意:
%   - 假设块衰落模型：信道在一个OFDM符号内保持不变
%   - 信号功率归一化为1
%
% 示例:
%   % 2×2 MIMO信道
%   tx = randn(2, 1000) + 1j*randn(2, 1000);
%   [rx, H] = rayleigh_channel(tx, 10, 2, 2);
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 输入验证
validateattributes(tx, {'numeric'}, {'2d'}, 'rayleigh_channel', 'tx');
validateattributes(snr_dB, {'numeric'}, {'scalar', 'real'}, ...
                   'rayleigh_channel', 'snr_dB');
validateattributes(num_rx, {'numeric'}, {'scalar', 'positive', 'integer'}, ...
                   'rayleigh_channel', 'num_rx');
validateattributes(num_tx, {'numeric'}, {'scalar', 'positive', 'integer'}, ...
                   'rayleigh_channel', 'num_tx');

% 检查tx维度
if size(tx, 1) ~= num_tx
    error('rayleigh_channel:DimensionMismatch', ...
          'tx的行数必须等于num_tx (%d != %d)', size(tx, 1), num_tx);
end

signal_length = size(tx, 2);

% 生成瑞利衰落信道系数
% 每个信道系数 h_ij ~ CN(0, 1)
% 实部和虚部独立同分布 ~ N(0, 1/2)
H = (randn(num_rx, num_tx, signal_length) + ...
     1j * randn(num_rx, num_tx, signal_length)) / sqrt(2);

% 信号通过信道
rx = zeros(num_rx, signal_length);
for t = 1:signal_length
    rx(:, t) = H(:, :, t) * tx(:, t);
end

% 计算噪声功率
% 假设信号功率为1
signal_power = mean(abs(rx(:)).^2);
noise_power = signal_power * 10^(-snr_dB/10);

% 添加AWGN噪声
noise = sqrt(noise_power/2) * (randn(num_rx, signal_length) + ...
                                1j * randn(num_rx, signal_length));
rx = rx + noise;

end
