function [tx1, tx2] = alamouti_encode_loop(sym)
%ALAMOUTI_ENCODE_LOOP Alamouti空时编码 (循环版本 - 用于性能对比)
%
% 语法:
%   [tx1, tx2] = alamouti_encode_loop(sym)
%
% 描述:
%   实现经典2×2 Alamouti空时分组码编码
%   使用for循环实现，用于与向量化版本进行性能对比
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
% 注意:
%   此函数用于性能对比测试，实际应用请使用向量化版本 alamouti_encode
%
% 参考文献:
%   S. M. Alamouti, "A simple transmit diversity technique for wireless
%   communications," IEEE JSAC, vol. 16, no. 8, pp. 1451-1458, Oct. 1998.
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 输入验证
validateattributes(sym, {'numeric'}, {'vector'}, 'alamouti_encode_loop', 'sym');

sym = sym(:);  % 确保为列向量
n = length(sym);

% 检查长度是否为偶数
if mod(n, 2) ~= 0
    error('alamouti_encode_loop:InvalidLength', ...
          '符号长度必须为偶数，当前长度为 %d', n);
end

% 预分配输出数组
tx1 = zeros(n, 1);
tx2 = zeros(n, 1);

% 循环编码（逐对处理）
for k = 1:2:n
    s1 = sym(k);
    s2 = sym(k+1);

    % 第一时隙
    tx1(k) = s1;
    tx2(k) = s2;

    % 第二时隙
    tx1(k+1) = -conj(s2);
    tx2(k+1) = conj(s1);
end

end
