function sym_hat = alamouti_decode_awgn(r)
%ALAMOUTI_DECODE_AWGN Alamouti单接收天线解码 (向量化版本)
%
% 语法:
%   sym_hat = alamouti_decode_awgn(r)
%
% 描述:
%   对AWGN信道下单接收天线的Alamouti编码信号进行解码
%   假设信道增益为1（完美信道估计）
%
% 输入:
%   r - 接收信号向量 (长度必须为偶数)
%
% 输出:
%   sym_hat - 解码后的符号估计
%
% 注意:
%   此函数假设h=1（完美信道估计），适用于AWGN信道
%
% 参考文献:
%   S. M. Alamouti, "A simple transmit diversity technique for wireless
%   communications," IEEE JSAC, vol. 16, no. 8, pp. 1451-1458, Oct. 1998.
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 输入验证
validateattributes(r, {'numeric'}, {'vector'}, 'alamouti_decode_awgn', 'r');

r = r(:);  % 确保为列向量
n = length(r);

% 检查长度是否为偶数
if mod(n, 2) ~= 0
    error('alamouti_decode_awgn:InvalidLength', ...
          '接收信号长度必须为偶数，当前长度为 %d', n);
end

% 向量化解码（消除for循环）
% 分离奇偶时刻的接收信号
r1 = r(1:2:end);  % 第1, 3, 5, ...时刻
r2 = r(2:2:end);  % 第2, 4, 6, ...时刻

% Alamouti组合（假设h=1）
s1_hat = (r1 + conj(r2)) / 2;
s2_hat = (r1 - conj(r2)) / 2;

% 交织重组为输出向量
sym_hat = reshape([s1_hat, s2_hat]', [], 1);

end