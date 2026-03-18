function tx_sig = ofdm_tx(freq_sym, Nfft, cpLen)
%OFDM_TX OFDM发送端处理
%
% 语法:
%   tx_sig = ofdm_tx(freq_sym, Nfft, cpLen)
%
% 描述:
%   将频域符号转换为时域OFDM信号
%   处理流程: IFFT → 添加循环前缀(CP) → 串行化
%
% 输入:
%   freq_sym - 频域符号矩阵 (Nfft × numSymbols)
%   Nfft     - FFT点数 (子载波数)
%   cpLen    - 循环前缀长度
%
% 输出:
%   tx_sig   - 时域发送信号 (串行列向量)
%
% 循环前缀(CP):
%   - 将OFDM符号的末尾cpLen个采样复制到开头
%   - 作用: 消除符号间干扰(ISI)和载波间干扰(ICI)
%   - 长度选择: 通常为Nfft的1/4或1/8
%
% 示例:
%   freq_sym = randn(64, 10) + 1j*randn(64, 10);
%   tx_sig = ofdm_tx(freq_sym, 64, 16);
%
% 作者: 项目改进团队
% 日期: 2026-03-18

% 输入验证
validateattributes(freq_sym, {'numeric'}, {'2d'}, 'ofdm_tx', 'freq_sym');
validateattributes(Nfft, {'numeric'}, {'scalar', 'positive', 'integer'}, ...
                   'ofdm_tx', 'Nfft');
validateattributes(cpLen, {'numeric'}, {'scalar', 'nonnegative', 'integer'}, ...
                   'ofdm_tx', 'cpLen');

% 检查CP长度
if cpLen >= Nfft
    error('ofdm_tx:InvalidCPLength', ...
          'CP长度(%d)必须小于FFT点数(%d)', cpLen, Nfft);
end

% 检查频域符号维度
if size(freq_sym, 1) ~= Nfft
    error('ofdm_tx:DimensionMismatch', ...
          'freq_sym的行数必须等于Nfft (%d != %d)', size(freq_sym, 1), Nfft);
end

% IFFT变换
time_sym = ifft(freq_sym, Nfft, 1);

% 添加循环前缀
cp = time_sym(end-cpLen+1:end, :);  % 取末尾cpLen个采样
tx_sig = [cp; time_sym];            % 添加到开头

% 串行化输出
tx_sig = tx_sig(:);

end