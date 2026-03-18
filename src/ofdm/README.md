# OFDM模块

本模块实现正交频分复用(OFDM)的发送和接收处理。

## 文件列表

### ofdm_tx.m
**功能**: OFDM发送端处理
- 输入: 频域符号矩阵
- 处理: IFFT → 添加CP → 串行化
- 输出: 时域发送信号

### ofdm_rx.m
**功能**: OFDM接收端处理
- 输入: 时域接收信号
- 处理: 串并转换 → 去除CP → FFT
- 输出: 频域符号矩阵

## 关键参数

- **Nfft**: FFT点数（子载波数）
  - 常用值: 64, 128, 256, 512, 1024

- **cpLen**: 循环前缀长度
  - 通常选择Nfft的1/4或1/8
  - 作用: 消除ISI和ICI

## 使用示例

```matlab
% OFDM调制
freq_sym = randn(64, 10) + 1j*randn(64, 10);  % 64子载波, 10个符号
tx_sig = ofdm_tx(freq_sym, 64, 16);

% OFDM解调
rx_sig = tx_sig + 0.1*randn(size(tx_sig));  % 加噪声
freq_sym_rx = ofdm_rx(rx_sig, 64, 16);
```

## 技术特性

- 向量化实现，高效处理
- 完整的参数验证
- 支持任意子载波数和CP长度

## 扩展方向

- 导频插入和提取
- 信道均衡
- 峰均比(PAPR)抑制
- 载波频偏(CFO)估计和补偿

## 参考文献

Y. Li and G. L. Stüber, "Orthogonal Frequency Division Multiplexing for Wireless Communications," Springer, 2006.
