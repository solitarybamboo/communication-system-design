function H_est = channel_estimation(rx_pilot, tx_pilot, method, varargin)
%CHANNEL_ESTIMATION 信道估计
%
% 语法:
%   H_est = channel_estimation(rx_pilot, tx_pilot, method)
%   H_est = channel_estimation(rx_pilot, tx_pilot, 'MMSE', snr_dB)
%
% 描述:
%   基于导频符号进行信道估计
%   支持LS（最小二乘）、MMSE（最小均方误差）等方法
%
% 输入:
%   rx_pilot - 接收的导频信号 (num_rx × num_pilots)
%   tx_pilot - 发送的导频信号 (num_tx × num_pilots)
%   method   - 估计方法: 'LS', 'MMSE'
%   snr_dB   - 信噪比 (仅MMSE方法需要)
%
% 输出:
%   H_est    - 估计的信道矩阵 (num_rx × num_tx)
%
% 方法说明:
%   LS   - 最小二乘估计，简单但在低SNR下不佳
%          H_est = Y * X^H * (X * X^H)^-1
%
%   MMSE - 最小均方误差估计，在低SNR下性能更好
%          H_est = Y * X^H * (X * X^H + σ²I)^-1
%
% 示例:
%   % LS估计
%   H_est = channel_estimation(rx_pilot, tx_pilot, 'LS');
%
%   % MMSE估计
%   H_est = channel_estimation(rx_pilot, tx_pilot, 'MMSE', 10);
%
% 参考文献:
%   [1] M. Morelli and U. Mengali, "A comparison of pilot-aided channel
%       estimation methods for OFDM systems," IEEE Trans. Signal Process.,
%       vol. 49, no. 12, pp. 3065-3073, Dec. 2001.
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 输入验证
validateattributes(rx_pilot, {'numeric'}, {'2d'}, ...
                   'channel_estimation', 'rx_pilot');
validateattributes(tx_pilot, {'numeric'}, {'2d'}, ...
                   'channel_estimation', 'tx_pilot');
validateattributes(method, {'char', 'string'}, {}, ...
                   'channel_estimation', 'method');

num_rx = size(rx_pilot, 1);
num_tx = size(tx_pilot, 1);
num_pilots = size(tx_pilot, 2);

% 检查维度
if size(rx_pilot, 2) ~= num_pilots
    error('channel_estimation:DimensionMismatch', ...
          'rx_pilot和tx_pilot的列数必须相同');
end

% 根据方法进行估计
switch upper(method)
    case 'LS'
        % 最小二乘估计
        % H_est = Y * X^H * (X * X^H)^-1
        H_est = rx_pilot * tx_pilot' * inv(tx_pilot * tx_pilot');

    case 'MMSE'
        % 最小均方误差估计
        if isempty(varargin)
            error('channel_estimation:MissingSNR', ...
                  'MMSE方法需要提供snr_dB参数');
        end
        snr_dB = varargin{1};
        validateattributes(snr_dB, {'numeric'}, {'scalar', 'real'}, ...
                           'channel_estimation', 'snr_dB');

        % 计算噪声方差
        snr_linear = 10^(snr_dB/10);
        noise_var = 1 / snr_linear;

        % H_est = Y * X^H * (X * X^H + σ²I)^-1
        XX_H = tx_pilot * tx_pilot';
        H_est = rx_pilot * tx_pilot' * inv(XX_H + noise_var * eye(num_tx));

    otherwise
        error('channel_estimation:InvalidMethod', ...
              '不支持的估计方法: %s (支持: LS, MMSE)', method);
end

end
