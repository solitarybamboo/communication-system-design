function freq_sym = ofdm_rx(rx_sig, Nfft, cpLen)
%OFDM_RX OFDM接收端处理
%
% 语法:
%   freq_sym = ofdm_rx(rx_sig, Nfft, cpLen)
%
% 描述:
%   将时域OFDM信号转换为频域符号
%   处理流程: 串并转换 → 去除循环前缀(CP) → FFT
%
% 输入:
%   rx_sig  - 接收的时域信号 (串行列向量)
%   Nfft    - FFT点数 (子载波数)
%   cpLen   - 循环前缀长度
%
% 输出:
%   freq_sym - 频域符号矩阵 (Nfft × numSymbols)
%
% 注意:
%   - 假设rx_sig长度是(Nfft+cpLen)的整数倍
%   - CP的去除对应发送端的添加操作
%
% 示例:
%   rx_sig = randn(800, 1);  % 10个OFDM符号, Nfft=64, cpLen=16
%   freq_sym = ofdm_rx(rx_sig, 64, 16);
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 输入验证
validateattributes(rx_sig, {'numeric'}, {'vector'}, 'ofdm_rx', 'rx_sig');
validateattributes(Nfft, {'numeric'}, {'scalar', 'positive', 'integer'}, ...
                   'ofdm_rx', 'Nfft');
validateattributes(cpLen, {'numeric'}, {'scalar', 'nonnegative', 'integer'}, ...
                   'ofdm_rx', 'cpLen');

% 检查CP长度
if cpLen >= Nfft
    error('ofdm_rx:InvalidCPLength', ...
          'CP长度(%d)必须小于FFT点数(%d)', cpLen, Nfft);
end

rx_sig = rx_sig(:);  % 确保为列向量
symLen = Nfft + cpLen;

% 检查信号长度
if mod(length(rx_sig), symLen) ~= 0
    error('ofdm_rx:InvalidSignalLength', ...
          '接收信号长度(%d)必须是(Nfft+cpLen)=%d的整数倍', ...
          length(rx_sig), symLen);
end

numSym = length(rx_sig) / symLen;

% 串并转换
rx_mat = reshape(rx_sig, symLen, numSym);

% 去除循环前缀
rx_mat = rx_mat(cpLen+1:end, :);

% FFT变换
freq_sym = fft(rx_mat, Nfft, 1);

end