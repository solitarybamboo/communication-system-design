function sym_hat = alamouti_decode_2rx_awgn(r1, r2)
%ALAMOUTI_DECODE_2RX_AWGN Alamouti双接收天线解码 (向量化版本)
%
% 语法:
%   sym_hat = alamouti_decode_2rx_awgn(r1, r2)
%
% 描述:
%   对AWGN信道下双接收天线的Alamouti编码信号进行最大比合并解码
%   获得2×2 MIMO的满分集增益
%   假设信道增益为1（完美信道估计）
%
% 输入:
%   r1 - 接收天线1的信号向量 (长度必须为偶数)
%   r2 - 接收天线2的信号向量 (长度必须与r1相同)
%
% 输出:
%   sym_hat - 解码后的符号估计
%
% 注意:
%   - 此函数假设h=1（完美信道估计），适用于AWGN信道
%   - 双接收天线提供4倍分集增益
%
% 参考文献:
%   S. M. Alamouti, "A simple transmit diversity technique for wireless
%   communications," IEEE JSAC, vol. 16, no. 8, pp. 1451-1458, Oct. 1998.
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 输入验证
validateattributes(r1, {'numeric'}, {'vector'}, 'alamouti_decode_2rx_awgn', 'r1');
validateattributes(r2, {'numeric'}, {'vector'}, 'alamouti_decode_2rx_awgn', 'r2');

r1 = r1(:);  % 确保为列向量
r2 = r2(:);
n = length(r1);

% 检查长度是否匹配
if length(r2) ~= n
    error('alamouti_decode_2rx_awgn:LengthMismatch', ...
          'r1和r2的长度必须相同 (r1: %d, r2: %d)', n, length(r2));
end

% 检查长度是否为偶数
if mod(n, 2) ~= 0
    error('alamouti_decode_2rx_awgn:InvalidLength', ...
          '接收信号长度必须为偶数，当前长度为 %d', n);
end

% 向量化解码（消除for循环）
% 分离奇偶时刻的接收信号
y1_1 = r1(1:2:end);  % 天线1，第1, 3, 5, ...时刻
y1_2 = r1(2:2:end);  % 天线1，第2, 4, 6, ...时刻
y2_1 = r2(1:2:end);  % 天线2，第1, 3, 5, ...时刻
y2_2 = r2(2:2:end);  % 天线2，第2, 4, 6, ...时刻

% 最大比合并（假设h=1）
s1_hat = (y1_1 + conj(y1_2) + y2_1 + conj(y2_2)) / 4;
s2_hat = (y1_1 - conj(y1_2) + y2_1 - conj(y2_2)) / 4;

% 交织重组为输出向量
sym_hat = reshape([s1_hat, s2_hat]', [], 1);

end