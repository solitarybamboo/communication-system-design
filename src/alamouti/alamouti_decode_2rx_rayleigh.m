function sym_hat = alamouti_decode_2rx_rayleigh(r1, r2, h11, h12, h21, h22)
%ALAMOUTI_DECODE_2RX_RAYLEIGH Alamouti双接收天线解码（瑞利信道）
%
% 语法:
%   sym_hat = alamouti_decode_2rx_rayleigh(r1, r2, h11, h12, h21, h22)
%
% 描述:
%   对瑞利衰落信道下双接收天线的Alamouti编码信号进行解码
%   使用实际的信道状态信息(CSI)进行最大比合并
%
% 输入:
%   r1  - 接收天线1的信号向量 (长度必须为偶数)
%   r2  - 接收天线2的信号向量 (长度必须与r1相同)
%   h11 - 发送天线1到接收天线1的信道系数向量
%   h12 - 发送天线2到接收天线1的信道系数向量
%   h21 - 发送天线1到接收天线2的信道系数向量
%   h22 - 发送天线2到接收天线2的信道系数向量
%
% 输出:
%   sym_hat - 解码后的符号估计
%
% 信道模型:
%   时刻t:   r1(t) = h11(t)*s1 + h12(t)*s2 + n1(t)
%            r2(t) = h21(t)*s1 + h22(t)*s2 + n2(t)
%
%   时刻t+1: r1(t+1) = -h11(t+1)*s2* + h12(t+1)*s1* + n1(t+1)
%            r2(t+1) = -h21(t+1)*s2* + h22(t+1)*s1* + n2(t+1)
%
% 解码方式:
%   使用线性组合实现最大似然检测
%
% 注意:
%   - 需要准确的信道状态信息（通过导频估计获得）
%   - 假设块衰落模型：连续两个符号周期内信道不变
%
% 示例:
%   % 假设已通过导频估计得到信道系数
%   sym_hat = alamouti_decode_2rx_rayleigh(r1, r2, h11, h12, h21, h22);
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 输入验证
validateattributes(r1, {'numeric'}, {'vector'}, ...
                   'alamouti_decode_2rx_rayleigh', 'r1');
validateattributes(r2, {'numeric'}, {'vector'}, ...
                   'alamouti_decode_2rx_rayleigh', 'r2');

r1 = r1(:);  % 确保为列向量
r2 = r2(:);
h11 = h11(:);
h12 = h12(:);
h21 = h21(:);
h22 = h22(:);

n = length(r1);

% 检查所有向量长度是否匹配
if any([length(r2), length(h11), length(h12), length(h21), length(h22)] ~= n)
    error('alamouti_decode_2rx_rayleigh:LengthMismatch', ...
          '所有输入向量的长度必须相同');
end

% 检查长度是否为偶数
if mod(n, 2) ~= 0
    error('alamouti_decode_2rx_rayleigh:InvalidLength', ...
          '接收信号长度必须为偶数，当前长度为 %d', n);
end

% 初始化输出
sym_hat = zeros(n, 1);

% Alamouti解码（使用实际信道系数）
% 分组处理每两个符号
for k = 1:2:n
    % 提取信道系数（假设块衰落，两个符号周期内不变）
    h11_k = h11(k);
    h12_k = h12(k);
    h21_k = h21(k);
    h22_k = h22(k);

    % 提取接收信号
    r1_k = r1(k);
    r1_kp1 = r1(k+1);
    r2_k = r2(k);
    r2_kp1 = r2(k+1);

    % 构造等效系统矩阵
    % [r1(k)    ]   [h11  h12] [s1]   [n1(k)    ]
    % [r1(k+1)*]  = [h12* -h11*][s2] + [n1(k+1)*]
    % [r2(k)    ]   [h21  h22]        [n2(k)    ]
    % [r2(k+1)*]    [h22* -h21*]      [n2(k+1)*]

    % 最大比合并
    s1_hat = (conj(h11_k) * r1_k + h12_k * conj(r1_kp1) + ...
              conj(h21_k) * r2_k + h22_k * conj(r2_kp1)) / ...
             (abs(h11_k)^2 + abs(h12_k)^2 + abs(h21_k)^2 + abs(h22_k)^2);

    s2_hat = (conj(h12_k) * r1_k - h11_k * conj(r1_kp1) + ...
              conj(h22_k) * r2_k - h21_k * conj(r2_kp1)) / ...
             (abs(h11_k)^2 + abs(h12_k)^2 + abs(h21_k)^2 + abs(h22_k)^2);

    sym_hat(k) = s1_hat;
    sym_hat(k+1) = s2_hat;
end

end
