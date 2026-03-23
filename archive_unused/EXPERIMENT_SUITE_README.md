# MIMO-OFDM 实验套件使用说明

## 1. 入口脚本

- 全量实验：

```matlab
run_experiment_suite('fast')
run_experiment_suite('full')
```

- 单组实验：

```matlab
run_experiment_group('evolution', 'fast')
run_experiment_group('coding', 'fast')
run_experiment_group('detector', 'fast')
run_experiment_group('estimation', 'fast')
run_experiment_group('channel_model', 'fast')
run_experiment_group('ideal_fix', 'fast')
run_experiment_group('robustness', 'fast')
run_experiment_group('repeatability', 'fast')
```

- 仅重绘图表：

```matlab
plot_experiment_suite(fullfile(pwd, 'results', 'experiment_suite_fast'))
plot_experiment_group('coding', fullfile(pwd, 'results', 'experiment_suite_fast'))
```

## 2. 快速模式与完整模式

- `fast`
  - 用于快速出图、检查趋势和调试脚本。
  - SNR 采样更稀疏，Monte Carlo 停止条件更宽松。

- `full`
  - 用于最终报告、答辩图和更平滑的曲线。
  - SNR 采样更密集，重复次数和帧数更多。

## 3. 结果目录

默认输出到：

```matlab
fullfile(pwd, 'results', 'experiment_suite_fast')
fullfile(pwd, 'results', 'experiment_suite_full')
```

目录结构如下：

- `figures/`
  - 所有 PNG 图
- `tables/`
  - 每组实验的 CSV 表格
- `mat/`
  - 每组实验的 MAT 数据，可用于后续重绘
- `figure_notes.md`
  - 每张图的中文说明
- `suite_summary.md`
  - 套件级运行说明

## 4. 8 组实验对应关系

- `evolution`
  - 五阶段系统演进、BER 总演进图、模块贡献柱状图、性能热力图、复杂度-性能图、路线图、雷达图
- `coding`
  - 编码链 BER 瀑布图、BLER 曲线
- `detector`
  - 检测器 BER/BLER 对比、星座图四连图
- `estimation`
  - 信道估计器 NMSE/BER/BLER 曲线、信道估计热力图
- `channel_model`
  - AWGN / 平坦 Rayleigh / 频率选择性多径 Rayleigh/TDL-C 对比
- `ideal_fix`
  - Ideal CSI 修复前后对比
- `robustness`
  - 导频间隔、多径时延扩展、终端速度敏感性分析
- `repeatability`
  - BER 箱线图、BLER 箱线图、NMSE 误差棒图

## 5. 说明

- 图标题、坐标轴和图例均采用中文，BER、BLER、NMSE、SNR 等缩写保留英文。
- 若本机缺少 5G Toolbox：
  - `NR-LDPC` 会退化为卷积码代理链
  - `TDL-C` 会退化为静态多径信道
  - 实验框架和绘图脚本仍可正常执行
- 若 MATLAB 启动存在首选项问题，可先设置：

```powershell
$env:MATLAB_PREFDIR='D:\data\communication\大三下\通信系统仿真\.matlab_prefs'
```
