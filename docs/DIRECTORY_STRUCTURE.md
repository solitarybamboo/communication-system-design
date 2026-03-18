# 项目目录结构说明（v2.1）

## 目录树（与当前仓库一致）

```text
work/
├── init.m
├── main.m
├── run_all_demos.m
├── startup.m
├── README.md
├── src/
│   ├── modulation/
│   │   ├── bpsk_mod.m
│   │   ├── bpsk_demod.m
│   │   └── README.md
│   ├── ofdm/
│   │   ├── ofdm_tx.m
│   │   ├── ofdm_rx.m
│   │   └── README.md
│   ├── alamouti/
│   │   ├── alamouti_encode.m
│   │   ├── alamouti_encode_loop.m
│   │   ├── alamouti_decode_awgn.m
│   │   ├── alamouti_decode_2rx_awgn.m
│   │   ├── alamouti_decode_2rx_awgn_loop.m
│   │   ├── alamouti_decode_2rx_rayleigh.m
│   │   └── README.md
│   ├── channel/
│   │   ├── rayleigh_channel.m
│   │   ├── channel_estimation.m
│   │   └── README.md
│   └── coding/
│       ├── soft_metric_quantize.m
│       ├── soft_metric_quantize_adaptive.m
│       └── README.md
├── simulation/
│   ├── sim_siso_ofdm.m
│   ├── sim_simo_ofdm.m
│   ├── sim_miso_alamouti_ofdm.m
│   ├── sim_mimo_alamouti_ofdm.m
│   ├── sim_mimo_alamouti_ofdm_coded_hard.m
│   ├── sim_mimo_alamouti_ofdm_coded.m
│   ├── sim_mimo_rayleigh_perfect_csi.m
│   ├── sim_mimo_rayleigh_with_estimation.m
│   ├── sim_coded_fixed_quantize.m
│   ├── sim_coded_adaptive_quantize.m
│   └── README.md
├── demos/
│   ├── compare_antenna_configs.m
│   ├── legacy_main_simulation.m
│   ├── showcase_v2_features.m
│   └── results/
├── docs/
│   ├── API_REFERENCE.md
│   ├── DIRECTORY_STRUCTURE.md
│   ├── STRUCTURE_OPTIMIZATION_REPORT.md
│   ├── 2.0更新计划.md
│   ├── 2.0更新日志.md
│   └── 2.1更新日志.md
└── .git/
```

## 分层职责

### 1. `src/`：核心算法层
- 仅放可复用的算法函数，不直接承载完整实验流程。
- 包含调制、OFDM、Alamouti、信道、软判决量化等基础能力。

### 2. `simulation/`：系统仿真层
- 组合 `src/` 中模块，形成可直接调用的端到端 BER 仿真函数。
- v2.1 新增 4 个仿真脚本：
  - `sim_mimo_rayleigh_perfect_csi.m`
  - `sim_mimo_rayleigh_with_estimation.m`
  - `sim_coded_fixed_quantize.m`
  - `sim_coded_adaptive_quantize.m`

### 3. `demos/`：展示与对比层
- 演示脚本负责绘图、对比和结果展示。
- 演示图像统一放在 `demos/results/`。

### 4. `docs/`：文档层
- 存放 API、目录说明、版本日志和结构优化报告。
- `2.1更新日志.md` 是当前版本的主要增量说明。

## 关键入口

- `init.m`: 初始化路径（推荐每次会话先执行）
- `main.m`: 主仿真入口
- `run_all_demos.m`: 一键运行演示集合
- `startup.m`: MATLAB 启动时自动初始化（可选）

## 快速使用

```matlab
% 1) 进入项目根目录
cd /path/to/work

% 2) 初始化路径
init

% 3) 运行主仿真
main

% 4) 运行全部演示
run_all_demos
```

## 统计（按当前目录）

- 核心函数（`src/`）：14 个 `.m`
- 系统仿真（`simulation/`）：10 个 `.m`
- 演示脚本（`demos/`）：3 个 `.m`
- 工具入口（根目录）：4 个 `.m`
- 文档（`docs/`）：6 个 `.md`

## 维护约定

- 新算法优先放入 `src/` 对应模块。
- 新场景仿真放入 `simulation/`。
- 新对比展示放入 `demos/`，输出图放 `demos/results/`。
- 每次功能迭代同步更新：`README.md`、`docs/2.x更新日志.md`、本文件。

---

文档版本: 2.1
更新日期: 2026-03-18
适用项目版本: v2.1