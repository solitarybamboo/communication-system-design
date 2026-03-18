function symbols = bpsk_mod(bits)
%BPSK_MOD 二进制相移键控(BPSK)调制
%
% 语法:
%   symbols = bpsk_mod(bits)
%
% 描述:
%   将二进制比特流调制为BPSK符号
%   调制映射: 0 → -1, 1 → +1
%
% 输入:
%   bits - 二进制比特向量 (0或1)
%
% 输出:
%   symbols - BPSK调制符号 (列向量)
%
% 特性:
%   - 单位能量归一化 (Es = 1)
%   - 符号间欧氏距离: d = 2
%
% 示例:
%   bits = [0; 1; 0; 1];
%   symbols = bpsk_mod(bits);  % 输出: [-1; 1; -1; 1]
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 输入验证
validateattributes(bits, {'numeric', 'logical'}, {}, 'bpsk_mod', 'bits');

% 检查比特值范围
if ~all(bits == 0 | bits == 1)
    error('bpsk_mod:InvalidBits', ...
          '输入比特必须为0或1');
end

% 0映射为-1，1映射为+1
symbols = 2*bits - 1;
symbols = symbols(:);  % 确保为列向量

end