function bits_hat = bpsk_demod(symbols)
%BPSK_DEMOD 二进制相移键控(BPSK)硬判决解调
%
% 语法:
%   bits_hat = bpsk_demod(symbols)
%
% 描述:
%   对BPSK符号进行硬判决解调
%   判决规则: real(symbol) > 0 → 1, 否则 → 0
%
% 输入:
%   symbols - BPSK接收符号 (可能包含噪声)
%
% 输出:
%   bits_hat - 解调后的二进制比特 (0或1的列向量)
%
% 判决边界:
%   判决门限为0，最大似然准则下最优
%
% 示例:
%   symbols = [-0.8; 1.2; -0.3; 0.9];
%   bits = bpsk_demod(symbols);  % 输出: [0; 1; 0; 1]
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 输入验证
validateattributes(symbols, {'numeric'}, {}, 'bpsk_demod', 'symbols');

% 硬判决: 实部大于0判1，否则判0
bits_hat = real(symbols) > 0;
bits_hat = double(bits_hat(:));  % 确保为列向量，转换为double类型

end