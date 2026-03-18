function [ber, H, sym_hat] = sim_mimo_rayleigh_perfect_csi(totalBits, Nfft, cpLen, snr_dB)
%SIM_MIMO_RAYLEIGH_PERFECT_CSI 2x2 MIMO Alamouti OFDM瑞利信道仿真（完美CSI）
%
% 语法:
%   ber = sim_mimo_rayleigh_perfect_csi(totalBits, Nfft, cpLen, snr_dB)
%   [ber, H, sym_hat] = sim_mimo_rayleigh_perfect_csi(totalBits, Nfft, cpLen, snr_dB)
%
% 描述:
%   在瑞利衰落信道下仿真2x2 MIMO Alamouti-OFDM系统
%   使用完美的信道状态信息（CSI）进行解码
%
% 输入:
%   totalBits - 仿真比特总数
%   Nfft      - OFDM子载波数
%   cpLen     - 循环前缀长度
%   snr_dB    - 信噪比 (dB)
%
% 输出:
%   ber     - 误比特率
%   H       - 信道矩阵 (可选)
%   sym_hat - 解码符号 (可选)
%
% 信道模型:
%   - 平坦瑞利衰落，块衰落假设
%   - 每个OFDM符号周期内信道保持不变
%   - 接收端完美已知CSI
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 保存原始比特数（用于最终BER计算）
originalBits = totalBits;

% 确保偶数长度
if mod(totalBits, 2) ~= 0
    totalBits = totalBits + 1;
end

% 生成随机比特
bits = randi([0 1], totalBits, 1);

% BPSK调制
sym = bpsk_mod(bits);

% Alamouti要求偶数长度
if mod(length(sym), 2) ~= 0
    sym = [sym; 1];
end

% OFDM要求符号数能被Nfft整除
pad_num = mod(Nfft - mod(length(sym), Nfft), Nfft);
if pad_num > 0
    sym = [sym; ones(pad_num, 1)];
end

% Alamouti编码
[s1_tx, s2_tx] = alamouti_encode(sym);

% 两根发射天线均分功率
s1_tx = s1_tx / sqrt(2);
s2_tx = s2_tx / sqrt(2);

% OFDM调制
freq1 = reshape(s1_tx, Nfft, []);
freq2 = reshape(s2_tx, Nfft, []);

tx1 = ofdm_tx(freq1, Nfft, cpLen);
tx2 = ofdm_tx(freq2, Nfft, cpLen);

% 构造发送信号矩阵 (2 x signal_length)
tx = [tx1(:)'; tx2(:)'];

% 通过瑞利信道
[rx, H] = rayleigh_channel(tx, snr_dB, 2, 2);

% OFDM解调
rx1 = rx(1, :)';
rx2 = rx(2, :)';

freq_rx1 = ofdm_rx(rx1, Nfft, cpLen);
freq_rx2 = ofdm_rx(rx2, Nfft, cpLen);

r1 = freq_rx1(:);
r2 = freq_rx2(:);

% 提取信道系数（每个OFDM符号一个信道实现）
% 因为使用了OFDM，需要对应到频域符号
n_ofdm_symbols = length(tx1) / (Nfft + cpLen);

% 简化处理：假设每个OFDM符号使用同一组信道系数
% 对于平坦衰落，频域所有子载波的信道系数相同
h11 = zeros(length(r1), 1);
h12 = zeros(length(r1), 1);
h21 = zeros(length(r1), 1);
h22 = zeros(length(r1), 1);

% 为每个频域符号分配信道系数
for i = 1:n_ofdm_symbols
    % 对应时域的中点位置
    t_idx = round((i-0.5) * (Nfft + cpLen));
    t_idx = min(t_idx, size(H, 3));

    % 频域符号索引
    f_start = (i-1) * Nfft + 1;
    f_end = i * Nfft;

    % 分配信道系数
    h11(f_start:f_end) = H(1, 1, t_idx);
    h12(f_start:f_end) = H(1, 2, t_idx);
    h21(f_start:f_end) = H(2, 1, t_idx);
    h22(f_start:f_end) = H(2, 2, t_idx);
end

% 使用完美CSI进行Alamouti解码
sym_hat = alamouti_decode_2rx_rayleigh(r1, r2, h11, h12, h21, h22);

% BPSK解调
bits_hat = bpsk_demod(sym_hat);

% 截取到原始长度
if length(bits_hat) < originalBits
    warning('sim_mimo_rayleigh_perfect_csi:BitLengthMismatch', ...
        'bits_hat shorter than originalBits (%d < %d), truncating to match.', ...
        length(bits_hat), originalBits);
    originalBits = length(bits_hat);
end
bits_hat = bits_hat(1:originalBits);

% 计算BER
ber = sum(bits(1:originalBits) ~= bits_hat) / originalBits;

end
