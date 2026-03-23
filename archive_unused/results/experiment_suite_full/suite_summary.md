# 实验套件说明

- 模式：`full`
- 结果目录：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full`
- 生成时间：`2026-03-22 20:57:38`
- 5G LDPC 工具箱可用：`1`
- 5G TDL 信道工具箱可用：`1`

## 运行入口

- `run_experiment_suite('full')`
- `run_experiment_group('coding', 'full')`
- `plot_experiment_group('coding', 'D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full')`

## 已生成的实验组

- `evolution`
- `coding`
- `detector`
- `estimation`
- `channel_model`
- `ideal_fix`
- `robustness`
- `repeatability`

## 关键说明

- 图表中的标题、坐标轴和图例统一采用中文，只有 BER、BLER、NMSE、SNR 等标准缩写保留英文。
- 若本机缺少 5G Toolbox，NR-LDPC 会退化为卷积码代理链路，TDL-C 会退化为静态多径信道，但实验入口和图表脚本仍可正常运行。
- `figure_notes.md` 中记录了每张图的用途说明，便于直接写入课程报告或答辩说明。
