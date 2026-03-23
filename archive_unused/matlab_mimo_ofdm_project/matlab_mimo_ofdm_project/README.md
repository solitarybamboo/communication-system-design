# MATLAB 2x2 STBC MIMO-OFDM 演进式仿真工程

这套工程按你的系统演进文档组织成五个阶段：

1. 阶段1：基础 OFDM + BPSK + Alamouti + AWGN
2. 阶段2：加入卷积码 + 硬判决 Viterbi
3. 阶段3：加入软判决 Viterbi
4. 阶段4：完整 2x2 STBC MIMO-OFDM 接收机（导频 + LS + ZF/MMSE）
5. 阶段5：LMMSE2D + NR-LDPC（可选，依赖 5G Toolbox）+ BER/BLER/NMSE

## 依赖

建议 MATLAB 版本：R2022b 及以上。

推荐工具箱：
- Communications Toolbox（卷积码/Viterbi）
- 5G Toolbox（可选，仅阶段5的 NR-LDPC 路径）

如果没有 5G Toolbox，阶段5 会自动回退到卷积码链路，但其它实验和图表仍可跑通。

## 快速开始

1. 把整个目录加入 MATLAB 路径。
2. 运行：

```matlab
run_all_experiments
```

会自动：
- 运行五阶段主实验
- 运行估计器对比实验
- 运行检测器对比实验
- 运行编码对比实验
- 保存 `results/*.mat` 与 `results/*.csv`
- 画出 BER/BLER/NMSE 主图、热力图和 CSI 图

## 你最该先看的脚本

- `run_all_experiments.m`：总控入口
- `run_single_stage.m`：单阶段运行入口
- `config/get_stage_config.m`：五阶段配置
- `src/sim/simulate_link.m`：主仿真循环
- `src/plot/plot_all_results.m`：统一画图

## 说明

### 1）为什么这里的 LMMSE2D 是“工程版”

这里给的是一个**可直接用于课程项目/汇报**的二维平滑式 LMMSE2D 实现：
- 先做 LS + 频域插值
- 再用频域/时域相关核做二维 Wiener 风格平滑

它的好处是：
- 代码短
- 稳定
- 结果容易复现
- 很适合做你的阶段性对照实验

### 2）为什么 NR-LDPC 做成可选

如果机器装了 5G Toolbox，会自动调用 `nrLDPCEncode/nrLDPCDecode` 相关函数。
如果没装，会自动回退到卷积码路径，同时保留实验框架不变。

### 3）这个工程最适合你怎么讲

建议按下面这条线讲：
- 基础链路能跑
- 加编码后抗误码提升
- 加软判决后编码增益释放
- 加导频和检测器后变成完整接收机
- 加 LMMSE2D/NR-LDPC/NMSE 后变成可分析、可对照、可答辩的最终系统
