function soft_bits = soft_metric_quantize(x, nsoft)

% x: 接收判决变量实部
% nsoft: 量化位数
% 输出范围: 0 ~ 2^nsoft-1
% 对于BPSK:
% -1 更像比特0
% +1 更像比特1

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