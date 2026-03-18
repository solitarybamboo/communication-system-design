# 项目结构优化报告（v2.1）

## 背景

v2.0 完成了核心算法与仿真能力增强，但在演示脚本与仿真函数边界上仍有优化空间。v2.1 的重点是让目录职责更稳定、函数复用更直接、维护成本更低。

## v2.1 结构优化目标

- 将可复用的系统仿真逻辑统一收敛到 `simulation/`
- 明确三层职责：`src/`（算法）→ `simulation/`（系统仿真）→ `demos/`（展示）
- 统一文档入口，移除失效路径和旧文件名引用

## 关键优化内容

### 1. 仿真层扩展与归位

新增并统一使用以下仿真函数：

- `simulation/sim_mimo_rayleigh_perfect_csi.m`
- `simulation/sim_mimo_rayleigh_with_estimation.m`
- `simulation/sim_coded_fixed_quantize.m`
- `simulation/sim_coded_adaptive_quantize.m`

这些函数由演示脚本调用，而不再将逻辑散落在演示流程内部。

### 2. 演示层与结果目录规范

- 演示脚本集中在 `demos/`
- 演示输出集中在 `demos/results/`
- `run_all_demos.m` 作为批量演示入口，便于教学与验收

### 3. 文档层统一

- 主文档：`README.md`
- 结构文档：`docs/DIRECTORY_STRUCTURE.md`
- 版本文档：`docs/2.1更新日志.md`

已去除对不存在文档（如旧版改进计划书路径、旧报告名）的引用。

## 当前结构快照

```text
核心算法: src/
系统仿真: simulation/ (10个仿真脚本)
演示展示: demos/ (+ results/)
版本文档: docs/2.0更新日志.md, docs/2.1更新日志.md
```

## 收益评估

### 可维护性
- 单一职责更明确，修改仿真逻辑时不需要同时修改多个演示脚本。

### 可复用性
- 新增仿真函数可被 `main.m`、`run_all_demos.m`、`demos/showcase_v2_features.m` 等多入口复用。

### 可读性
- 新成员可按“算法-仿真-演示”路径快速理解工程结构。

## 兼容性

- 保持对 v2.0 的功能兼容。
- 主要变化在目录职责与调用组织，现有核心算法接口不变。

## 后续建议

- 为 `simulation/` 增加统一 I/O 约定文档（输入参数、可选输出、默认值）。
- 给 `demos/` 增加批处理参数（是否保存图像、输出目录、随机种子）。
- 引入基础回归检查（关键 SNR 点 BER 阈值）。

---

报告版本: 2.1
更新时间: 2026-03-18
对应项目版本: v2.1