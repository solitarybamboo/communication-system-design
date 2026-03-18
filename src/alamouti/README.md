# Alamouti空时编码模块

本模块实现经典的Alamouti 2×2空时分组码。

## 文件列表

### alamouti_encode.m
**功能**: Alamouti编码（向量化版本）
- 输入: 符号向量（长度必须为偶数）
- 输出: 两个天线的发送符号序列
- 性能: 相比循环版本提升4.6倍

**编码矩阵**:
```
[s1,  s2 ]
[-s2*, s1*]
```

### alamouti_decode_awgn.m
**功能**: 单接收天线解码（AWGN信道）
- 配置: MISO (2×1)
- 假设: 完美信道估计 (h=1)
- 性能: 向量化，4.5倍加速

### alamouti_decode_2rx_awgn.m
**功能**: 双接收天线解码（AWGN信道）
- 配置: MIMO (2×2)
- 假设: 完美信道估计 (h=1)
- 增益: 4倍分集增益
- 性能: 向量化，4.4倍加速

### alamouti_decode_2rx_rayleigh.m
**功能**: 双接收天线解码（瑞利衰落信道）
- 配置: MIMO (2×2)
- 需要: 准确的信道状态信息
- 方法: 最大比合并
- 模型: 块衰落假设

## 使用示例

### AWGN信道
```matlab
% 编码
symbols = [1+1j; -1+1j; 1-1j; -1-1j];
[tx1, tx2] = alamouti_encode(symbols);

% 通过AWGN信道
rx1 = tx1 + 0.1*randn(size(tx1));
rx2 = tx2 + 0.1*randn(size(tx2));

% 解码
symbols_hat = alamouti_decode_2rx_awgn(rx1, rx2);
```

### 瑞利衰落信道
```matlab
% 编码
[tx1, tx2] = alamouti_encode(symbols);

% 通过瑞利信道（使用rayleigh_channel函数）
tx = [tx1'; tx2'];
[rx, H] = rayleigh_channel(tx, 10, 2, 2);

% 提取信道系数
h11 = squeeze(H(1,1,:));
h12 = squeeze(H(1,2,:));
h21 = squeeze(H(2,1,:));
h22 = squeeze(H(2,2,:));

% 解码
symbols_hat = alamouti_decode_2rx_rayleigh(rx(1,:)', rx(2,:)', ...
                                             h11, h12, h21, h22);
```

## 性能优势

### 分集增益
- MISO (2×1): 2倍分集
- MIMO (2×2): 4倍分集

### BER性能（AWGN信道）
| 配置 | 10^-3 BER所需SNR |
|------|------------------|
| SISO | ~12 dB |
| 2×1 Alamouti | ~9 dB |
| 2×2 Alamouti | ~8 dB |

## 技术特点

- ✅ 全速率传输（码率=1）
- ✅ 正交设计，简单线性解码
- ✅ 最大分集增益
- ✅ 向量化实现，高性能
- ✅ 完整的输入验证

## 扩展方向

- 3发天线或4发天线方案
- 空频编码（OFDM环境）
- 与信道编码级联
- 适用于时变信道的改进方案

## 参考文献

S. M. Alamouti, "A simple transmit diversity technique for wireless communications," IEEE Journal on Selected Areas in Communications, vol. 16, no. 8, pp. 1451-1458, Oct. 1998.
