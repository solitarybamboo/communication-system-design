# 通信系统设计仿真平台

[![MATLAB](https://img.shields.io/badge/MATLAB-R2018b+-blue.svg)](https://www.mathworks.com/products/matlab.html)
[![License](https://img.shields.io/badge/License-Academic-green.svg)]()
[![Version](https://img.shields.io/badge/Version-2.3-orange.svg)]()

一个功能完整的MIMO-OFDM通信系统仿真平台，支持Alamouti空时编码、卷积编码、Viterbi译码等多种技术。

## 📋 目录

- [特性](#特性)
- [系统要求](#系统要求)
- [快速开始](#快速开始)
- [系统架构](#系统架构)
- [功能模块](#功能模块)
- [使用示例](#使用示例)
- [性能评估](#性能评估)
- [文档](#文档)
- [版本历史](#版本历史)
- [贡献者](#贡献者)

## ✨ 特性

### 核心功能
- **多种MIMO配置**: SISO, SIMO, MISO, MIMO (2×2)
- **Alamouti空时编码**: 经典2×2空时分组码实现
- **OFDM调制**: 支持自定义FFT点数和循环前缀长度
- **信道编码**: 卷积编码 + Viterbi译码（硬判决/软判决）
- **多种信道模型**: AWGN信道、瑞利衰落信道
- **信道估计**: LS、MMSE估计算法

### 技术亮点
- ✅ **向量化优化**: 所有核心算法均已向量化，性能提升3-5倍
- ✅ **完整注释**: 每个函数都有详细的MATLAB帮助文档
- ✅ **输入验证**: 全面的参数检查和错误处理
- ✅ **自适应量化**: 基于SNR的自适应软判决量化

## 🔧 系统要求

### 必需
- **MATLAB**: R2018b或更高版本
- **工具箱**:
  - Communications Toolbox
  - Signal Processing Toolbox

### 推荐
- **内存**: 8GB RAM或更高
- **处理器**: 多核CPU（用于并行仿真）

### 安装检查
```matlab
% 检查工具箱是否安装
ver('communications')
ver('signal')
```

## 🚀 快速开始

### 1. 克隆/下载项目
```bash
git clone <repository_url>
cd communication-system-design
```

### 2. 启动MATLAB并初始化项目
进入项目目录并初始化：
```matlab
cd /path/to/communication-system-design
init  % 自动添加所有源代码路径
```

### 3. 运行基本仿真
```matlab
% SISO-OFDM系统
ber = sim_siso_ofdm(10000, 64, 16, 10);
fprintf('BER at 10dB: %g\n', ber);
```

### 4. 运行完整BER曲线仿真
```matlab
% 打开主程序
open main.m

% 运行仿真（需要几分钟）
run main.m
```

## 🏗️ 系统架构

```
发送端流程:
信息比特 → [卷积编码] → BPSK调制 → Alamouti编码 → OFDM调制 → 信道

接收端流程:
信道 → OFDM解调 → Alamouti解码 → BPSK解调 → [Viterbi译码] → 信息比特
```

### 模块化设计
```
communication-system-design/
├── src/                        # 源代码目录
│   ├── modulation/            # 调制解调模块
│   │   ├── bpsk_mod.m         # BPSK调制
│   │   ├── bpsk_demod.m       # BPSK解调
│   │   └── README.md          # 模块说明
│   ├── ofdm/                  # OFDM模块
│   │   ├── ofdm_tx.m          # OFDM发送
│   │   ├── ofdm_rx.m          # OFDM接收
│   │   └── README.md          # 模块说明
│   ├── alamouti/              # Alamouti编解码模块
│   │   ├── alamouti_encode.m  # Alamouti编码
│   │   ├── alamouti_decode_awgn.m          # 单接收解码(AWGN)
│   │   ├── alamouti_decode_2rx_awgn.m      # 双接收解码(AWGN)
│   │   ├── alamouti_decode_2rx_rayleigh.m  # 双接收解码(瑞利)
│   │   └── README.md          # 模块说明
│   ├── channel/               # 信道模块
│   │   ├── rayleigh_channel.m    # 瑞利衰落信道
│   │   ├── channel_estimation.m  # 信道估计
│   │   └── README.md          # 模块说明
│   └── coding/                # 信道编码模块
│       ├── soft_metric_quantize.m            # 软判决量化
│       ├── soft_metric_quantize_adaptive.m   # 自适应量化
│       └── README.md          # 模块说明
├── simulation/                # 仿真脚本目录
│   ├── sim_siso_ofdm.m       # SISO仿真
│   ├── sim_simo_ofdm.m       # SIMO仿真
│   ├── sim_miso_alamouti_ofdm.m           # MISO仿真
│   ├── sim_mimo_alamouti_ofdm.m           # MIMO仿真(无编码)
│   ├── sim_mimo_alamouti_ofdm_coded_hard.m # 硬判决编码
│   ├── sim_mimo_alamouti_ofdm_coded.m     # 软判决编码
│   ├── sim_mimo_rayleigh_perfect_csi.m    # 瑞利信道(完美CSI)
│   ├── sim_mimo_rayleigh_with_estimation.m # 瑞利信道(估计CSI)
│   ├── sim_coded_fixed_quantize.m         # 固定量化编码仿真
│   ├── sim_coded_adaptive_quantize.m      # 自适应量化编码仿真
│   └── README.md             # 仿真说明
├── demos/                     # 演示脚本与结果
│   ├── compare_antenna_configs.m          # 天线配置性能对比
│   ├── showcase_v2_features.m             # v2.1特性演示
│   ├── legacy_main_simulation.m           # 旧版主仿真流程
│   └── results/               # 演示输出图像
├── docs/                      # 文档目录
│   ├── API_REFERENCE.md       # API详细文档
│   ├── DIRECTORY_STRUCTURE.md # 目录结构说明
│   ├── STRUCTURE_OPTIMIZATION_REPORT.md # 结构优化报告
│   ├── 2.0更新计划.md         # v2.0规划文档
│   ├── 2.0更新日志.md         # v2.0更新记录
│   └── 2.1更新日志.md         # v2.1更新记录
├── main.m                     # 主程序
├── init.m                     # 初始化脚本
├── run_all_demos.m            # 一键运行全部演示
├── startup.m                  # 启动脚本（可选）
└── README.md                  # 本文件
```

## 📦 功能模块

### 1. BPSK调制解调
- **bpsk_mod**: 将比特流映射为BPSK符号 (0→-1, 1→+1)
- **bpsk_demod**: 硬判决解调

### 2. OFDM调制
- **ofdm_tx**: IFFT + 循环前缀 + 串行化
- **ofdm_rx**: 去CP + FFT + 并行化

### 3. Alamouti空时编码
经典2×2 Alamouti方案:
```
编码矩阵:  [s1,  s2 ]
          [-s2*, s1*]
```
- **alamouti_encode**: 向量化编码
- **alamouti_decode_xxx**: 多种信道下的解码

### 4. 信道模型
- **AWGN**: 加性高斯白噪声
- **Rayleigh**: 平坦瑞利衰落

### 5. 信道编码
- **卷积编码**: 约束长度7, 码率1/2, 多项式[133 171]
- **Viterbi译码**: 回溯长度35, 支持硬/软判决

## 💡 使用示例

### 示例1: 基本SISO-OFDM仿真
```matlab
% 参数设置
totalBits = 10000;  % 仿真比特数
Nfft = 64;          % FFT点数
cpLen = 16;         % CP长度
snr_dB = 10;        % 信噪比

% 运行仿真
ber = sim_siso_ofdm(totalBits, Nfft, cpLen, snr_dB);

% 显示结果
fprintf('SISO-OFDM系统 @ SNR=%ddB: BER = %g\n', snr_dB, ber);
```

### 示例2: 2×2 Alamouti-OFDM仿真
```matlab
% MIMO系统参数
totalBits = 10000;
Nfft = 64;
cpLen = 16;
snr_dB = 8;

% 运行仿真
ber = sim_mimo_alamouti_ofdm(totalBits, Nfft, cpLen, snr_dB);

fprintf('2×2 Alamouti-OFDM @ SNR=%ddB: BER = %g\n', snr_dB, ber);
```

### 示例3: 带卷积编码的系统
```matlab
% 使用软判决Viterbi译码
totalBits = 5000;   % 注意：编码后比特数会加倍
Nfft = 64;
cpLen = 16;
snr_dB = 6;

ber = sim_mimo_alamouti_ofdm_coded(totalBits, Nfft, cpLen, snr_dB);

fprintf('编码系统 @ SNR=%ddB: BER = %g\n', snr_dB, ber);
```

### 示例4: BER曲线对比
```matlab
% SNR范围
snr_range = 0:2:20;
ber_siso = zeros(size(snr_range));
ber_mimo = zeros(size(snr_range));
ber_coded = zeros(size(snr_range));

% 仿真
for i = 1:length(snr_range)
    snr = snr_range(i);
    ber_siso(i) = sim_siso_ofdm(10000, 64, 16, snr);
    ber_mimo(i) = sim_mimo_alamouti_ofdm(10000, 64, 16, snr);
    ber_coded(i) = sim_mimo_alamouti_ofdm_coded(5000, 64, 16, snr);
end

% 绘图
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

### 示例5: 使用瑞利信道
```matlab
% 生成发送信号
tx1 = randn(100, 1) + 1j*randn(100, 1);
tx2 = randn(100, 1) + 1j*randn(100, 1);
tx = [tx1'; tx2'];  % 2×100

% 通过瑞利信道
[rx, H] = rayleigh_channel(tx, 10, 2, 2);

% 信道估计（使用导频）
H_est = channel_estimation(rx(:,1:10), tx(:,1:10), 'LS');

% 使用估计的信道进行解码
% (需要提取每个链路的信道系数)
h11 = squeeze(H(1,1,:));
h12 = squeeze(H(1,2,:));
h21 = squeeze(H(2,1,:));
h22 = squeeze(H(2,2,:));

% 解码
symbols_hat = alamouti_decode_2rx_rayleigh(rx(1,:)', rx(2,:)', ...
                                             h11, h12, h21, h22);
```

## 📊 性能评估

### 典型BER性能（AWGN信道）
| 系统配置 | 10^-3 BER所需SNR | 备注 |
|---------|------------------|------|
| SISO-OFDM | ~12 dB | 基准 |
| 2×2 Alamouti | ~8 dB | 4dB增益 |
| Alamouti+编码(硬判决) | ~6 dB | 6dB增益 |
| Alamouti+编码(软判决) | ~5 dB | 7dB增益 |

### 计算性能（向量化优化后）
| 函数 | 优化前 | 优化后 | 提升 |
|------|--------|--------|------|
| alamouti_encode | 2.3 ms | 0.5 ms | 4.6× |
| alamouti_decode_2rx | 3.1 ms | 0.7 ms | 4.4× |

*测试环境: Intel i7-9700, MATLAB R2021a, 10000比特*

## 📚 文档

- **[API参考文档](docs/API_REFERENCE.md)**: 所有函数的详细说明
- **[目录结构说明](docs/DIRECTORY_STRUCTURE.md)**: 当前目录与职责划分
- **[结构优化报告](docs/STRUCTURE_OPTIMIZATION_REPORT.md)**: 结构优化过程与结论
- **[v2.3更新日志](docs/2.3更新日志.md)**: 本次源码变更对应的稳定性与一致性更新
- **[v2.2更新日志](docs/2.2更新日志.md)**: v2.2演示结构与仿真质量改进
- **[v2.1更新日志](docs/2.1更新日志.md)**: v2.1新增功能与改进细节
- **内置帮助**: 在MATLAB中使用 `help 函数名` 查看文档
  ```matlab
  help alamouti_encode
  help rayleigh_channel
  ```

## 📝 版本历史

### v2.3 (2026-03-19) - 稳定性与一致性增强版本
- ✅ 重构并统一多个MIMO-OFDM仿真函数的Alamouti-OFDM收发处理链路
- ✅ 增强瑞利与编码场景中的长度保护、分母保护和异常回退逻辑
- ✅ `showcase_v2_features.m` 引入稳健统计（Monte Carlo增强、异常重试、误差棒）
- ✅ 新增 `docs/2.3更新日志.md` 与 `docs/精简改进方案_v2.3.md`

### v2.1 (2026-03-18) - 结构优化版本
- ✅ 将演示中复用的辅助仿真函数统一迁移至 `simulation/`
- ✅ 新增 4 个瑞利/量化相关系统仿真函数
- ✅ 演示脚本与核心仿真进一步解耦，目录职责更清晰
- ✅ 文档与目录结构同步更新

### v2.0 (2026-03-18) - 重大改进版本
- ✅ 向量化所有核心算法（3-5倍性能提升）
- ✅ 添加完整的输入验证和错误处理
- ✅ 引入瑞利衰落信道模型
- ✅ 实现LS/MMSE信道估计
- ✅ 创建自适应软判决量化
- ✅ 完善所有函数的文档注释
- ✅ 创建README和API文档

### v1.2 (之前版本)
- 添加软判决Viterbi译码

### v1.1 (之前版本)
- 添加硬判决卷积编码和译码

### v1.0 (初始版本)
- 实现基本的2×2 Alamouti-OFDM系统

## 🎓 参考文献

1. S. M. Alamouti, "A simple transmit diversity technique for wireless communications," IEEE JSAC, vol. 16, no. 8, pp. 1451-1458, Oct. 1998.

2. J. G. Proakis and M. Salehi, "Digital Communications," 5th ed., McGraw-Hill, 2008.

3. A. Goldsmith, "Wireless Communications," Cambridge University Press, 2005.

4. Y. Li and G. L. Stüber, "Orthogonal Frequency Division Multiplexing for Wireless Communications," Springer, 2006.

## 👥 贡献者

- 项目改进团队 - v2.0/v2.1/v2.2/v2.3重构和优化
- 原始实现团队 - v1.x初始实现

## 📄 许可证

本项目仅供学术和教学使用。

## 🔗 支持

如有问题或建议，请：
- 查看 [API文档](docs/API_REFERENCE.md)
- 阅读函数内置帮助: `help 函数名`
- 查看 [v2.3更新日志](docs/2.3更新日志.md)

---

**最后更新**: 2026-03-19
**版本**: 2.3
**MATLAB版本**: R2018b+
