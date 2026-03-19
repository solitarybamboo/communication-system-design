# 2x2 STBC MIMO-OFDM Matlab 仿真说明

## 1. 当前系统方案

本工程实现的是一个 `2发2收` 的 `STBC MIMO-OFDM` 仿真系统，主链路如下：

`信息比特 -> 卷积编码 -> 交织 -> BPSK 调制 -> Alamouti 空时编码 -> OFDM 调制 -> 2x2 Rayleigh 多径信道 -> 导频 LS 信道估计 -> Alamouti 合并/ZF/MMSE -> 解调 -> 解交织 -> Viterbi 译码 -> BER 统计`

当前版本支持以下能力：

- `2x2` MIMO 真实信道模型，不再使用简单的 `tx1 + tx2` 理想叠加。
- `Rayleigh` 多径块衰落信道，支持体现 OFDM 对频率选择性衰落的作用。
- 导频插入与 `LS` 信道估计。
- `Ideal CSI` 与 `LS CSI` 两种接收模式对比。
- `ZF` 与 `MMSE` 两种检测模式对比。
- 未编码、硬判决卷积码、软判决卷积码三类 BER 对比。
- 比特交织与解交织。
- 基于近似 `LLR` 的软信息生成，而不是简单硬切片。

## 2. 主要文件说明

- `main.m`
  - 主入口，负责配置仿真场景、跑 BER 曲线、画图并导出结果。
- `default_sim_config.m`
  - 系统默认参数配置，包括 `Nfft`、`cpLen`、导频位置、信道长度、译码参数等。
- `sim_mimo_stbc_ofdm.m`
  - 核心仿真流程，负责发射、信道、接收、译码和 BER 统计。
- `channel_mimo_ofdm.m`
  - 2x2 Rayleigh 多径信道与噪声模型。
- `insert_pilots.m` / `estimate_channel_ls.m`
  - 导频插入与 LS 信道估计。
- `alamouti_decode_2rx.m`
  - 基于 2 接收天线和信道矩阵的 Alamouti 合并。
- `calc_llr_bpsk.m` / `quantize_llr_for_viterbi.m`
  - 软判决 LLR 生成与量化。
- `interleave_bits.m` / `deinterleave_bits.m`
  - 交织和解交织模块。

## 3. 当前系统相比初始版本提升了什么

### 初始版本

- OFDM、BPSK、Alamouti、卷积码的基础链路已经具备。
- 但 `2x2` 接收模型仍然是理想化加法，未显式建模真实 MIMO 信道矩阵。
- 没有导频和信道估计，无法体现接收端 CSI 获取误差。
- 软判决较粗糙，更多是简单量化。

### 当前版本

- 把理想叠加模型升级成了真实 `2x2` MIMO 多径信道。
- 加入了导频和 `LS` 信道估计，可以比较理想 CSI 与实际估计 CSI 的性能差距。
- 接收端从“理想平均”改为依据 `h11, h12, h21, h22` 做 Alamouti 合并。
- 新增 `ZF/MMSE` 对比，便于说明接收算法差异。
- 新增交织和近似 `LLR` 软判决，提升编码链路的抗衰落能力。
- 输出图像和结果表更适合直接做课程报告或答辩展示。

## 4. 如何运行

在 Matlab 当前目录切换到本工程后运行：

```matlab
main
```

运行后会自动：

- 输出各个场景的 BER 数值。
- 生成更直观的结果图。
- 在 `results/` 目录中保存：
  - `ber_overview.png`
  - `ber_gain_at_4dB.png`
  - `ber_results.csv`

如果本机 Matlab 启动存在首选项插件报错，可临时指定本地首选项目录，例如：

```powershell
$env:MATLAB_PREFDIR='D:\data\communication\大三下\通信系统仿真\.matlab_prefs'
matlab -noFigureWindows -batch "main"
```

## 5. 结果图怎么看更直观

- `BER Overview`
  - 用来总览所有方案，直观看到理想 CSI、LS CSI、编码、软判决和 MMSE 的整体影响。
- `LS-CSI Improvement Path`
  - 聚焦更接近实际系统的 `LS CSI` 条件，看不同增强手段是如何一步步压低 BER 的。
- `What Improves BER Most at 4 dB`
  - 用柱状图突出在一个典型中低 SNR 点，各种改进带来的实际收益，适合放在报告分析页。

## 6. 更新记录

### Update 1: 初始课程设计版本

- 完成 SISO、SIMO、MISO、2x2 Alamouti OFDM 基础仿真。
- 支持未编码、硬判决卷积码、软判决卷积码的 BER 对比。

### Update 2: 系统模型升级

- 重构为真实 `2x2 STBC MIMO-OFDM` 链路。
- 引入 `Rayleigh` 多径信道和真实 2x2 信道矩阵。
- 新增导频插入和 `LS` 信道估计。
- 支持 `Ideal CSI` 与 `LS CSI` 两种模式切换。

### Update 3: 接收端与编码增强

- 接收端合并改为基于实际信道的 Alamouti 解码。
- 新增 `ZF` / `MMSE` 检测对比。
- 新增交织与解交织。
- 用近似 `LLR` 软信息替代原来的简单软量化。

### Update 4: 结果展示增强

- 主脚本增加多场景统一管理。
- 输出总览 BER 图、关键改进对比图和 CSV 结果表。
- 绘图风格更适合答辩、课程报告和论文插图。

## 7. 后续还可以继续扩展的方向

- 把 `LS` 信道估计升级为 `LMMSE`。
- 加入更高阶调制方式，如 `QPSK` 或 `16QAM`。
- 对比不同导频密度对估计精度和频谱效率的影响。
- 扩展到时变信道或加入多普勒频移。
- 尝试 `Turbo` 或 `LDPC` 编码，进一步提升性能。
