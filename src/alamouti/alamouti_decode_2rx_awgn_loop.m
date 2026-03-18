function sym_hat = alamouti_decode_2rx_awgn_loop(r1, r2)
%ALAMOUTI_DECODE_2RX_AWGN_LOOP Alamouti双接收天线解码 (循环版本 - 用于性能对比)
%
% 语法:
%   sym_hat = alamouti_decode_2rx_awgn_loop(r1, r2)
%
% 描述:
%   对AWGN信道下双接收天线的Alamouti编码信号进行最大比合并解码
%   使用for循环实现，用于与向量化版本进行性能对比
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
%   - 此函数用于性能对比测试，实际应用请使用向量化版本 alamouti_decode_2rx_awgn
%   - 假设h=1（完美信道估计），适用于AWGN信道
%   - 双接收天线提供4倍分集增益
%
% 参考文献:
%   S. M. Alamouti, "A simple transmit diversity technique for wireless
%   communications," IEEE JSAC, vol. 16, no. 8, pp. 1451-1458, Oct. 1998.
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 输入验证
validateattributes(r1, {'numeric'}, {'vector'}, 'alamouti_decode_2rx_awgn_loop', 'r1');
validateattributes(r2, {'numeric'}, {'vector'}, 'alamouti_decode_2rx_awgn_loop', 'r2');

r1 = r1(:);  % 确保为列向量
r2 = r2(:);
n = length(r1);

% 检查长度是否匹配
if length(r2) ~= n
    error('alamouti_decode_2rx_awgn_loop:LengthMismatch', ...
          'r1和r2的长度必须相同 (r1: %d, r2: %d)', n, length(r2));
end

% 检查长度是否为偶数
if mod(n, 2) ~= 0
    error('alamouti_decode_2rx_awgn_loop:InvalidLength', ...
          '接收信号长度必须为偶数，当前长度为 %d', n);
end

% 预分配输出数组
sym_hat = zeros(n, 1);

% 循环解码（逐对处理）
% 接收信号模型：
%   时刻t:   r1(t) = s1 + n1(t),  r2(t) = s1 + n2(t)
%   时刻t+1: r1(t+1) = -s2* + n1(t+1),  r2(t+1) = -s2* + n2(t+1)
for k = 1:2:n
    % 提取两个时刻的接收信号
    y1_1 = r1(k);      % 天线1，第1时刻
    y1_2 = r1(k+1);    % 天线1，第2时刻
    y2_1 = r2(k);      % 天线2，第1时刻
    y2_2 = r2(k+1);    % 天线2，第2时刻

    % 最大比合并（假设h=1）
    % s1的估计
    s1_hat = (y1_1 + conj(y1_2) + y2_1 + conj(y2_2)) / 4;

    % s2的估计
    s2_hat = (y1_1 - conj(y1_2) + y2_1 - conj(y2_2)) / 4;

    % 输出
    sym_hat(k) = s1_hat;
    sym_hat(k+1) = s2_hat;
end

end
