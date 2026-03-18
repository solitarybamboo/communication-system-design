function soft_bits = soft_metric_quantize(x, nsoft)
%SOFT_METRIC_QUANTIZE 软判决度量量化
%
% 语法:
%   soft_bits = soft_metric_quantize(x, nsoft)
%
% 描述:
%   将实数判决变量量化为整数软判决值
%   用于Viterbi软判决译码
%
% 输入:
%   x     - 接收判决变量（实数向量）
%   nsoft - 量化比特数 (推荐: 3, 即8级量化)
%
% 输出:
%   soft_bits - 量化后的软判决值 (范围: 0 ~ 2^nsoft-1)
%
% 量化规则:
%   对于BPSK:
%     x=-2 → 0   (强确信为比特0)
%     x= 0 → 中间值 (不确定)
%     x=+2 → 2^nsoft-1 (强确信为比特1)
%
% 注意:
%   - 固定量化范围为[-2, 2]
%   - 对于更高性能，请使用soft_metric_quantize_adaptive函数
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 输入验证
validateattributes(x, {'numeric'}, {'real'}, 'soft_metric_quantize', 'x');
validateattributes(nsoft, {'numeric'}, {'scalar', 'positive', 'integer', '<=', 8}, ...
                   'soft_metric_quantize', 'nsoft');

L = 2^nsoft - 1;

% 先限制范围，避免极端值影响
x = max(min(x, 2), -2);

% 映射到 0~L
% x=-2 -> 0
% x= 0 -> 中间值
% x=+2 -> L
soft_bits = round((x + 2) / 4 * L);

% 防止越界
soft_bits = max(min(soft_bits, L), 0);
soft_bits = soft_bits(:);

end