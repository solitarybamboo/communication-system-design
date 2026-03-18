function [tx1, tx2] = alamouti_encode(sym)
%ALAMOUTI_ENCODE Alamouti空时编码 (向量化版本)
%
% 语法:
%   [tx1, tx2] = alamouti_encode(sym)
%
% 描述:
%   实现经典2×2 Alamouti空时分组码编码
%   编码矩阵: [s1,  s2 ]
%            [-s2*, s1*]
%   其中s1, s2是连续的调制符号，*表示共轭
%
% 输入:
%   sym - 调制符号向量 (长度必须为偶数)
%
% 输出:
%   tx1 - 天线1发送的符号序列
%   tx2 - 天线2发送的符号序列
%
% 参考文献:
%   S. M. Alamouti, "A simple transmit diversity technique for wireless
%   communications," IEEE JSAC, vol. 16, no. 8, pp. 1451-1458, Oct. 1998.
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 输入验证
validateattributes(sym, {'numeric'}, {'vector'}, 'alamouti_encode', 'sym');

sym = sym(:);  % 确保为列向量
n = length(sym);

% 检查长度是否为偶数
if mod(n, 2) ~= 0
    error('alamouti_encode:InvalidLength', ...
          '符号长度必须为偶数，当前长度为 %d', n);
end

% 向量化编码（消除for循环）
% 将奇数和偶数位置的符号分离
s_odd = sym(1:2:end);   % s1, s3, s5, ...
s_even = sym(2:2:end);  % s2, s4, s6, ...

% 构造发送序列
tx1 = reshape([s_odd, -conj(s_even)]', [], 1);  % [s1; -s2*; s3; -s4*; ...]
tx2 = reshape([s_even, conj(s_odd)]', [], 1);   % [s2; s1*; s4; s3*; ...]

end