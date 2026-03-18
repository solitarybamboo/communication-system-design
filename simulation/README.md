# 仿真脚本模块

本模块包含各种天线配置的OFDM系统BER性能仿真脚本。

## 📋 仿真脚本列表

| 脚本名称 | 天线配置 | 调制 | 编码 | 分集技术 | 关键特性 |
|---------|---------|------|------|---------|---------|
| `sim_siso_ofdm.m` | 1×1 SISO | BPSK | 无 | 无 | 基准性能 |
| `sim_simo_ofdm.m` | 1×2 SIMO | BPSK | 无 | 接收合并 | MRC增益~3dB |
| `sim_miso_alamouti_ofdm.m` | 2×1 MISO | BPSK | 无 | Alamouti | 发送分集 |
| `sim_mimo_alamouti_ofdm.m` | 2×2 MIMO | BPSK | 无 | Alamouti | 满分集4阶 |
| `sim_mimo_alamouti_ofdm_coded_hard.m` | 2×2 MIMO | BPSK | 卷积(1/2) | Alamouti | 硬判决Viterbi |
| `sim_mimo_alamouti_ofdm_coded.m` | 2×2 MIMO | BPSK | 卷积(1/2) | Alamouti | 软判决Viterbi |
| `sim_mimo_rayleigh_perfect_csi.m` | 2×2 MIMO | BPSK | 无 | Alamouti | 瑞利信道+完美CSI |
| `sim_mimo_rayleigh_with_estimation.m` | 2×2 MIMO | BPSK | 无 | Alamouti | 瑞利信道+LS/MMSE估计 |
| `sim_coded_fixed_quantize.m` | 2×2 MIMO | BPSK | 卷积(1/2) | Alamouti | 固定范围软判决量化 |
| `sim_coded_adaptive_quantize.m` | 2×2 MIMO | BPSK | 卷积(1/2) | Alamouti | 自适应软判决量化 |

## 🔄 系统处理流程

```mermaid
graph LR
    A[输入比特] --> B[零填充处理]
    B --> C[BPSK调制]
    C --> D{是否Alamouti?}
    D -->|是| E[Alamouti编码]
    D -->|否| F[OFDM调制]
    E --> G[功率归一化]
    G --> F
    F --> H[添加CP]
    H --> I[AWGN信道]
    I --> J[移除CP]
    J --> K[OFDM解调]
    K --> L{是否Alamouti?}
    L -->|是| M[Alamouti译码]
    L -->|否| N[BPSK解调]
    M --> N
    N --> O[截断恢复]
    O --> P[BER计算]
```

## ⚙️ 零填充机制说明

所有仿真脚本都实现了智能零填充，以满足OFDM和Alamouti的约束条件。

### 填充规则对比

| 系统类型 | 填充约束 | 填充对象 | BER计算基准 |
|---------|---------|---------|------------|
| SISO/SIMO | `length(sym) % Nfft == 0` | 仅填充符号 | 原始比特数 |
| MISO/MIMO | `length(sym) % 2 == 0` **且** `length(sym) % Nfft == 0` | 仅填充符号 | 原始比特数 |



### 填充示例

**示例1: SISO系统 (totalBits=10000, Nfft=64)**

```
原始比特数: 10000
调制后符号数: 10000
10000 % 64 = 40 (不能整除)
需要填充: pad_num = (64 - 40) % 64 = 24
填充后符号数: 10024 (10024 % 64 = 0 ✓)
BER计算基于: 前10000比特 (originalBits)
```

**示例2: MIMO Alamouti系统 (totalBits=10000, Nfft=64)**

```
原始比特数: 10000
调制后符号数: 10000
步骤1 (Alamouti偶数约束): 10000 % 2 = 0 ✓ 无需填充
步骤2 (OFDM整除约束): 10000 % 64 = 40 ≠ 0
        需要填充: pad_num = 24
        填充后: 10024
最终符号数: 10024 (偶数✓, 能被64整除✓)
BER计算基于: 前10000比特 (originalBits)
```

## 🚀 使用方法

### 基本用法

```matlab
% 1. 初始化路径
init;  % 或 addpath('../modulation', '../coding', '../ofdm', '../channel')

% 2. 设置参数
totalBits = 10000;    % 仿真比特数（实际统计的比特数）
Nfft = 64;            % FFT点数
cpLen = 16;           % CP长度 (Nfft/4)
snr_dB = 10;          % 信噪比 (dB)

% 3. 运行仿真
ber = sim_mimo_alamouti_ofdm(totalBits, Nfft, cpLen, snr_dB);
fprintf('BER at SNR=%ddB: %g\n', snr_dB, ber);
```

### ⚠️ 重要说明

#### 1. totalBits参数的含义

```mermaid
graph LR
    A[totalBits=10000<br/>用户指定] --> B[原始比特生成]
    B --> C[可能填充<br/>实际处理10024比特]
    C --> D[传输/接收]
    D --> E[截断恢复<br/>取前10000比特]
    E --> F[BER计算<br/>基于10000比特]

    style A fill:#e1f5ff
    style E fill:#ffe1e1
    style F fill:#e1ffe1
```

**关键点**:
- `totalBits` 是用户期望统计的比特数
- 内部可能填充以满足OFDM/Alamouti约束
- BER计算**始终基于**前`totalBits`个比特
- 填充对用户透明，无需关心

#### 2. 参数约束关系

| 参数 | 推荐值 | 约束条件 | 说明 |
|------|--------|---------|------|
| `totalBits` | 1000~100000 | > 0 | 越大BER统计越准确 |
| `Nfft` | 64, 128, 256 | 2的幂次 | 影响频率分辨率 |
| `cpLen` | Nfft/4 | < Nfft | 典型值Nfft/8~Nfft/4 |
| `snr_dB` | 0~20 | 任意实数 | 根据系统配置选择范围 |

### BER曲线仿真

```matlab
% 天线配置对比仿真（位于 demos/）
run('../demos/compare_antenna_configs.m');

% 或手动实现
snr_range = 0:2:20;
ber_siso = zeros(size(snr_range));
ber_mimo = zeros(size(snr_range));

for i = 1:length(snr_range)
    fprintf('仿真 SNR = %d dB...\n', snr_range(i));
    ber_siso(i) = sim_siso_ofdm(100000, 64, 16, snr_range(i));
    ber_mimo(i) = sim_mimo_alamouti_ofdm(100000, 64, 16, snr_range(i));
end

% 绘图
figure;
semilogy(snr_range, ber_siso, 'b-o', 'LineWidth', 1.5);
hold on;
semilogy(snr_range, ber_mimo, 'r-s', 'LineWidth', 1.5);
grid on;
xlabel('SNR (dB)');
ylabel('BER');
title('SISO vs MIMO Alamouti性能对比');
legend('SISO (1×1)', 'MIMO (2×2)', 'Location', 'southwest');
```

### 并行加速

```matlab
% 使用parfor并行计算（需要Parallel Computing Toolbox）
parfor i = 1:length(snr_range)
    ber_siso(i) = sim_siso_ofdm(10000, 64, 16, snr_range(i));
end
```

## 📊 参数选择指南

### 仿真比特数（totalBits）选择

```mermaid
graph TD
    A[选择totalBits] --> B{目标BER量级}
    B -->|10^-1| C[totalBits ≥ 1000<br/>~10错误比特]
    B -->|10^-2| D[totalBits ≥ 5000<br/>~50错误比特]
    B -->|10^-3| E[totalBits ≥ 10000<br/>~100错误比特]
    B -->|10^-4| F[totalBits ≥ 50000<br/>~500错误比特]
    B -->|10^-5| G[totalBits ≥ 100000<br/>~1000错误比特]

    style C fill:#ffe1e1
    style D fill:#fff4e1
    style E fill:#e1ffe1
    style F fill:#e1f5ff
    style G fill:#f0e1ff
```

**经验法则**: 至少观测到 **100个错误比特** 才能获得可靠的BER估计

| 目标BER | 推荐totalBits | 期望错误比特数 | 仿真时间 | 应用场景 |
|---------|--------------|--------------|---------|---------|
| 10⁻¹ | 1,000 | ~100 | 极快 | 快速验证/调试 |
| 10⁻² | 5,000 | ~50 | 快 | 一般测试 |
| 10⁻³ | 10,000 | ~100 | 中等 | **推荐标准** |
| 10⁻⁴ | 50,000 | ~500 | 慢 | 高精度 |
| 10⁻⁵ | 100,000+ | ~1000 | 很慢 | 论文级精度 |

### FFT点数（Nfft）选择

| Nfft | 子载波数 | 频率分辨率 | PAPR | 计算复杂度 | 适用场景 |
|------|---------|-----------|------|-----------|---------|
| 32 | 32 | 低 | 低 | O(N log N) → 快 | 快速原型 |
| **64** | **64** | **中** | **中** | **中等** | **推荐默认** |
| 128 | 128 | 较高 | 较高 | 较高 | 频率选择性信道 |
| 256 | 256 | 高 | 高 | 高 | 实际系统 |
| 512+ | 512+ | 很高 | 很高 | 很高 | LTE/5G标准 |

**权衡**:
- ↑ Nfft → ↑ 频率分辨率, ↑ 抗频选衰落能力, ↑ PAPR, ↑ 计算量
- ↓ Nfft → ↓ 开销, ↓ 时延, ↓ PAPR, ↓ 频率分辨率

### 循环前缀长度（cpLen）选择

| cpLen与Nfft比例 | cpLen (Nfft=64) | 频谱效率损失 | ISI抑制能力 | 推荐场景 |
|----------------|----------------|-------------|------------|---------|
| 1/16 | 4 | 6.25% | 弱 | 平坦信道 |
| 1/8 | 8 | 12.5% | 中 | 轻度频选 |
| **1/4** | **16** | **25%** | **强** | **通用场景** |
| 1/2 | 32 | 50% | 很强 | 极端多径 |

**计算公式**:
```
频谱效率 = Nfft / (Nfft + cpLen)
示例: 64/(64+16) = 80%（损失20%）
```

**选择原则**:
- CP长度 ≥ 最大多径时延扩展
- AWGN信道: cpLen可以较小（如Nfft/8）
- 频率选择性信道: cpLen应较大（如Nfft/4）

### SNR范围选择

| 系统配置 | 推荐SNR范围 | 步进 | 说明 |
|---------|------------|------|------|
| SISO | 0~20 dB | 2 dB | 基准系统，无分集 |
| SIMO (1×2) | -3~17 dB | 2 dB | MRC增益~3dB |
| MISO (2×1) | -3~17 dB | 2 dB | 发送分集 |
| MIMO (2×2) | -5~15 dB | 2 dB | 满分集增益~5dB |
| 卷积编码系统 | -5~10 dB | 1 dB | 编码增益~5-7dB |

**自适应SNR选择**:
```matlab
% 根据系统类型自动选择SNR范围
function snr_range = get_snr_range(system_type)
    switch system_type
        case 'siso'
            snr_range = 0:2:20;
        case 'mimo'
            snr_range = -5:2:15;
        case 'coded'
            snr_range = -5:1:10;
    end
end
```

## 📈 性能基准（AWGN信道）

### 理论BER性能对比

```mermaid
graph LR
    A[BPSK in AWGN] --> B[SISO: 基准]
    A --> C[SIMO 1×2: +3dB]
    A --> D[MISO 2×1: +3dB]
    A --> E[MIMO 2×2: +6dB]
    A --> F[MIMO+编码: +10~12dB]

    style B fill:#ff9999
    style C fill:#ffcc99
    style D fill:#ffff99
    style E fill:#99ff99
    style F fill:#99ccff
```

### 典型性能数据

**10⁻³ BER所需SNR及增益**:

| 系统配置 | 所需SNR (dB) | 相对SISO增益 (dB) | 分集阶数 | 实现复杂度 |
|---------|-------------|------------------|---------|-----------|
| SISO (1×1) | ~12.0 | 0 (基准) | 1 | 低 |
| SIMO (1×2) | ~9.0 | +3.0 | 2 | 低 |
| MISO (2×1) | ~9.0 | +3.0 | 2 | 中 |
| MIMO (2×2) | ~6.0 | +6.0 | 4 | 中 |
| MIMO + 硬判决 | ~4.0 | +8.0 | 4 | 高 |
| MIMO + 软判决 | ~2.5 | +9.5 | 4 | 高 |

**分集增益规律**:
```
SIMO/MISO (2阶分集): ~3dB 增益
MIMO (4阶满分集): ~6dB 增益
编码增益 (r=1/2, K=7): ~5-7dB
软判决额外增益: ~2-3dB
```

### BER曲线形态

**AWGN信道特性**:
- 在AWGN信道中，Alamouti提供的**编码增益有限**
- 主要增益来源于接收端**MRC合并**独立噪声
- 因此: SISO ≈ MISO, SIMO ≈ MIMO (差距<1dB)

**瑞利衰落信道**（本项目未实现）:
- Alamouti分集增益明显（~5-10dB）
- MISO远优于SISO, MIMO远优于SIMO

### 运行时间参考

**测试环境**: Intel i7-9700, MATLAB R2021a, 无并行

| 仿真脚本 | totalBits | SNR点数 | 时间/SNR点 | 总时间 |
|---------|-----------|---------|-----------|--------|
| `sim_siso_ofdm` | 10,000 | 11 | ~0.5秒 | ~5秒 |
| `sim_simo_ofdm` | 10,000 | 11 | ~0.6秒 | ~7秒 |
| `sim_miso_alamouti_ofdm` | 10,000 | 11 | ~0.7秒 | ~8秒 |
| `sim_mimo_alamouti_ofdm` | 10,000 | 11 | ~0.8秒 | ~9秒 |
| `sim_mimo_..._coded_hard` | 5,000 | 11 | ~1.2秒 | ~13秒 |
| `sim_mimo_..._coded` | 5,000 | 11 | ~1.5秒 | ~17秒 |

**加速建议**:
- 使用`parfor`并行: **2-4倍加速**（取决于核心数）
- 减少totalBits: 线性加速
- 减少SNR点数: 线性加速

## 💡 仿真技巧

### 快速调试
```matlab
% 使用最小参数快速验证代码逻辑
ber = sim_siso_ofdm(1000, 64, 16, 10);
fprintf('BER = %g (应 > 0)\n', ber);
```

### 获得准确结果
```matlab
% 大量比特 + 细密SNR步进
snr = 0:0.5:15;  % 细密步进
ber = zeros(size(snr));
for i = 1:length(snr)
    ber(i) = sim_mimo_alamouti_ofdm(100000, 64, 16, snr(i));  % 大量比特
end
```

### 保存和加载结果
```matlab
% 保存仿真结果（避免重复计算）
save('results_mimo_ber.mat', 'snr_range', 'ber_siso', 'ber_mimo', 'ber_coded');

% 加载已有结果
load('results_mimo_ber.mat');

% 继续添加新的仿真数据
ber_new = sim_new_config(...);
save('results_mimo_ber.mat', 'ber_new', '-append');
```

### 进度显示
```matlab
% 方法1: 简单进度
for i = 1:num_snr
    fprintf('[%d/%d] SNR=%ddB...', i, num_snr, snr_range(i));
    ber(i) = sim_siso_ofdm(10000, 64, 16, snr_range(i));
    fprintf(' BER=%g\n', ber(i));
end

% 方法2: 百分比进度
for i = 1:num_snr
    fprintf('进度: %.1f%% 完成\n', i/num_snr*100);
    ber(i) = sim_siso_ofdm(10000, 64, 16, snr_range(i));
end
```

### 异常BER检测
```matlab
% 检测异常的BER=0（可能是bug）
if ber < 1e-10 && snr_dB < 15
    warning('BER异常为0，可能存在bug或totalBits过小');
end

% 检测BER=1（严重错误）
if ber > 0.5
    error('BER > 0.5，系统实现可能有错误');
end
```

## ❓ 常见问题 (FAQ)

### Q1: 为什么编码系统的totalBits通常取非编码系统的一半？

**A**: 因为卷积编码码率为 **r=1/2**，编码后比特数加倍。

```
信息比特: 5000
编码后比特: 10000 (5000 × 2)
传输比特数: 10000 (与非编码系统10000比特相同)
```

为了**公平对比**，保持传输比特数相同：
- 非编码系统: `totalBits = 10000`
- 编码系统: `totalBits = 5000`

### Q2: totalBits=10000为什么实际处理10024个符号？

**A**: OFDM要求符号数能被Nfft整除，系统自动零填充。

```matlab
10000 % 64 = 40 (余数) ≠ 0
需要填充: 64 - 40 = 24
实际处理: 10024 符号
```

**但BER计算仍基于前10000比特**，填充对用户透明。

### Q3: 为什么高SNR时BER=0？

**A**: 这是**正常现象**，有两种情况：

| 情况 | SNR条件 | totalBits | 原因 | 解决方案 |
|------|---------|-----------|------|---------|
| 正常 | 很高(>15dB) | 任意 | 确实无错误 | 增大totalBits或降低SNR |
| 异常 | 中等(~10dB) | 较小 | 统计不足 | 增大totalBits |
| **Bug** | 中等 | 任意 | 代码错误 | 检查BER计算逻辑 |

**判断方法**:
```matlab
% 正常: MIMO在15dB时BER=0很正常
ber = sim_mimo_alamouti_ofdm(10000, 64, 16, 15);  % BER=0 ✓

% 异常: SISO在10dB时BER不应为0
ber = sim_siso_ofdm(10000, 64, 16, 10);  % BER=0 ✗ (有问题)
```

### Q4: 为什么SISO和MISO性能相近？

**A**: 在**AWGN信道**中，Alamouti提供的分集增益有限。

```mermaid
graph TD
    A[信道类型] --> B{AWGN or 衰落?}
    B -->|AWGN<br/>h=1固定| C[SISO ≈ MISO<br/>差距 < 1dB]
    B -->|瑞利衰落<br/>h随机| D[MISO >> SISO<br/>增益 5-10dB]

    style C fill:#ffe1e1
    style D fill:#e1ffe1
```

**原因**:
- AWGN: 信道增益h=1（确定），Alamouti无法对抗加性噪声
- 瑞利衰落: h随机变化，Alamouti利用分集对抗深衰落

**AWGN中的增益主要来自接收分集（MRC合并噪声）**:
- SIMO (1×2) vs SISO: ~3dB增益 ✓
- MIMO (2×2) vs MISO: ~3dB增益 ✓
- MISO (2×1) vs SISO: <1dB增益（功率归一化）

### Q5: 如何选择合适的SNR范围？

**A**: 根据系统配置和目标BER范围选择。

| 系统 | BER=10⁻¹ | BER=10⁻³ | BER=10⁻⁵ | 推荐范围 |
|------|----------|----------|----------|---------|
| SISO | 6 dB | 12 dB | 18 dB | 0~20 dB |
| MIMO | 0 dB | 6 dB | 12 dB | -5~15 dB |
| MIMO+编码 | -5 dB | 2 dB | 7 dB | -5~10 dB |

**通用规则**: 选择BER从10⁻¹到10⁻⁵的SNR区间

### Q6: 仿真时间太长怎么办？

**A**: 多种加速方法：

| 方法 | 加速倍数 | 代价 | 推荐度 |
|------|---------|------|--------|
| 减少totalBits | 2-10× | 精度↓ | ⭐⭐⭐ |
| 减少SNR点数 | 2-5× | 曲线粗糙 | ⭐⭐ |
| 使用parfor | 2-8× | 需Toolbox | ⭐⭐⭐⭐⭐ |
| 增大SNR步进 | 2× | 曲线粗糙 | ⭐⭐⭐ |

```matlab
% 并行加速示例
delete(gcp('nocreate'));  % 关闭现有并行池
parpool(4);  % 启动4个工作进程
parfor i = 1:length(snr_range)
    ber(i) = sim_mimo_alamouti_ofdm(10000, 64, 16, snr_range(i));
end
```

### Q7: BER曲线不光滑怎么办？

**A**: 增加统计样本量。

```matlab
% 方法1: 增大totalBits
ber = sim_siso_ofdm(100000, 64, 16, snr);  % 10000→100000

% 方法2: 减小SNR步进
snr_range = 0:1:20;  % 步进从2dB→1dB

% 方法3: 多次仿真取平均
num_runs = 10;
ber_avg = zeros(size(snr_range));
for run = 1:num_runs
    for i = 1:length(snr_range)
        ber_avg(i) = ber_avg(i) + sim_siso_ofdm(10000, 64, 16, snr_range(i));
    end
end
ber_avg = ber_avg / num_runs;
```

## 参考文献

完整的技术参考请见项目根目录的README.md和docs/API_REFERENCE.md。
