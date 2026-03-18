# 仿真脚本模块

本模块包含各种系统配置的BER性能仿真脚本。

## 文件列表

### sim_siso_ofdm.m
**配置**: SISO (1×1)
**技术**: BPSK + OFDM
**信道**: AWGN
**编码**: 无

### sim_simo_ofdm.m
**配置**: SIMO (1×2)
**技术**: BPSK + OFDM + 接收分集
**信道**: AWGN
**编码**: 无
**增益**: MRC合并增益

### sim_miso_alamouti_ofdm.m
**配置**: MISO (2×1)
**技术**: BPSK + Alamouti + OFDM
**信道**: AWGN
**编码**: 无
**增益**: 2倍发送分集

### sim_mimo_alamouti_ofdm.m
**配置**: MIMO (2×2)
**技术**: BPSK + Alamouti + OFDM
**信道**: AWGN
**编码**: 无
**增益**: 4倍满分集

### sim_mimo_alamouti_ofdm_coded_hard.m
**配置**: MIMO (2×2)
**技术**: 卷积编码 + BPSK + Alamouti + OFDM
**译码**: 硬判决Viterbi
**增益**: 分集增益 + 编码增益

### sim_mimo_alamouti_ofdm_coded.m
**配置**: MIMO (2×2)
**技术**: 卷积编码 + BPSK + Alamouti + OFDM
**译码**: 软判决Viterbi（3bit量化）
**增益**: 分集增益 + 编码增益 + 软判决增益

## 使用方法

### 单点仿真
```matlab
% 初始化路径
init;

% 设置参数
totalBits = 10000;    % 仿真比特数
Nfft = 64;            % FFT点数
cpLen = 16;           % CP长度
snr_dB = 10;          % 信噪比

% 运行仿真
ber = sim_mimo_alamouti_ofdm(totalBits, Nfft, cpLen, snr_dB);
fprintf('BER at SNR=%ddB: %g\n', snr_dB, ber);
```

### BER曲线仿真
```matlab
% SNR范围
snr_range = 0:2:20;
num_snr = length(snr_range);

% 预分配
ber_siso = zeros(1, num_snr);
ber_mimo = zeros(1, num_snr);
ber_coded = zeros(1, num_snr);

% 仿真循环
for i = 1:num_snr
    snr = snr_range(i);
    fprintf('仿真SNR = %d dB...\n', snr);

    ber_siso(i) = sim_siso_ofdm(10000, 64, 16, snr);
    ber_mimo(i) = sim_mimo_alamouti_ofdm(10000, 64, 16, snr);
    ber_coded(i) = sim_mimo_alamouti_ofdm_coded(5000, 64, 16, snr);
end

% 绘制BER曲线
figure;
semilogy(snr_range, ber_siso, 'b-o', 'DisplayName', 'SISO');
hold on;
semilogy(snr_range, ber_mimo, 'r-s', 'DisplayName', '2×2 Alamouti');
semilogy(snr_range, ber_coded, 'g-^', 'DisplayName', 'Alamouti+编码');
grid on;
xlabel('SNR (dB)');
ylabel('BER');
title('不同系统配置的BER性能对比');
legend('Location', 'southwest');
```

### 并行仿真（加速）
```matlab
% 使用parfor并行计算
parfor i = 1:num_snr
    ber_siso(i) = sim_siso_ofdm(10000, 64, 16, snr_range(i));
end
```

## 参数选择指南

### 仿真比特数（totalBits）
```
目标BER     推荐比特数      说明
10^-1       1000           快速测试
10^-2       5000           一般仿真
10^-3       10000          准确仿真
10^-4       50000          高精度
10^-5       100000+        需要大量时间
```

**经验法则**: 至少统计100个错误比特

### FFT点数（Nfft）
```
Nfft     子载波数    频率分辨率    计算复杂度
32       32         低           低
64       64         中           中等（推荐）
128      128        较高         较高
256      256        高           高
512+     512+       很高         很高
```

### 循环前缀长度（cpLen）
```
比例         典型值(Nfft=64)    开销     ISI抑制能力
1/16         4                 6.25%    较弱
1/8          8                 12.5%    中等
1/4          16                25%      强（推荐）
1/2          32                50%      很强（开销大）
```

### SNR范围
```
系统配置              推荐SNR范围    步进
SISO                 0~20 dB       2 dB
SIMO/MISO           -5~15 dB       2 dB
MIMO Alamouti       -5~15 dB       2 dB
编码系统             -5~10 dB       1 dB
```

## 性能基准

### 典型BER性能（AWGN信道）
| 系统配置 | 10^-3 BER所需SNR | 相对SISO增益 |
|---------|------------------|--------------|
| SISO | ~12 dB | 基准 |
| SIMO (1×2) | ~10 dB | 2 dB |
| MISO (2×1) | ~9 dB | 3 dB |
| MIMO (2×2) | ~8 dB | 4 dB |
| MIMO+硬判决编码 | ~6 dB | 6 dB |
| MIMO+软判决编码 | ~5 dB | 7 dB |

### 运行时间参考
测试环境: Intel i7-9700, MATLAB R2021a

| 仿真脚本 | 比特数 | SNR点数 | 运行时间 |
|---------|--------|---------|----------|
| sim_siso_ofdm | 10000 | 11 | ~5秒 |
| sim_mimo_alamouti_ofdm | 10000 | 11 | ~8秒 |
| sim_mimo_alamouti_ofdm_coded | 5000 | 11 | ~15秒 |

## 仿真技巧

### 快速调试
```matlab
% 使用少量比特和少数SNR点
ber = sim_siso_ofdm(1000, 64, 16, 10);  % 快速验证
```

### 准确结果
```matlab
% 使用大量比特
ber = sim_siso_ofdm(100000, 64, 16, 10);  % 准确统计
```

### 保存结果
```matlab
% 保存仿真数据
save('ber_results.mat', 'snr_range', 'ber_siso', 'ber_mimo', 'ber_coded');

% 加载结果
load('ber_results.mat');
```

### 进度显示
```matlab
for i = 1:num_snr
    fprintf('进度: %d/%d (%.1f%%)\n', i, num_snr, i/num_snr*100);
    ber(i) = sim_siso_ofdm(10000, 64, 16, snr_range(i));
end
```

## 扩展方向

- 添加瑞利信道仿真
- 支持更多天线配置（4×4, 8×8）
- 实现OFDMA多用户场景
- 添加实际信道估计（非完美CSI）
- 支持更多调制方式
- 实现自适应调制编码(AMC)

## 常见问题

**Q: 为什么编码系统仿真比特数减半？**
A: 因为卷积编码码率为1/2，编码后比特数加倍。为保持传输比特数相同，信息比特数需减半。

**Q: 如何选择合适的SNR范围？**
A: 一般选择BER从10^-1到10^-5的范围，不同系统配置的SNR范围不同。

**Q: 仿真时间太长怎么办？**
A: 使用并行计算（parfor）或减少仿真比特数和SNR点数。

**Q: BER曲线不光滑怎么办？**
A: 增加仿真比特数或使用更细的SNR步进。

## 参考文献

完整的技术参考请见项目根目录的README.md和docs/API_REFERENCE.md。
