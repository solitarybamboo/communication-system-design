# 调制解调模块

本模块包含数字调制和解调功能。

## 文件列表

### bpsk_mod.m
**功能**: BPSK调制
- 输入: 二进制比特 (0或1)
- 输出: BPSK符号 (-1或+1)
- 映射: 0→-1, 1→+1

### bpsk_demod.m
**功能**: BPSK硬判决解调
- 输入: BPSK符号
- 输出: 二进制比特
- 判决: real(symbol)>0→1, 否则→0

## 使用示例

```matlab
% BPSK调制
bits = [0; 1; 0; 1];
symbols = bpsk_mod(bits);  % 输出: [-1; 1; -1; 1]

% BPSK解调
received = [-0.8; 1.2; -0.3; 0.9];
bits_hat = bpsk_demod(received);  % 输出: [0; 1; 0; 1]
```

## 扩展方向

未来可添加:
- QPSK调制/解调
- 16QAM调制/解调
- 64QAM调制/解调
- 软判决解调

## 参考文献

J. G. Proakis, "Digital Communications," 5th ed., McGraw-Hill, 2008.
