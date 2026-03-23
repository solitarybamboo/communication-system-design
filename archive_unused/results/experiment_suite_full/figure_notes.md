# 图表说明

- 结果目录：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full`
- 模式：`full`
- 生成时间：`2026-03-22 20:50:52`

## evolution_ber_vs_snr.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\evolution_ber_vs_snr.png`
- 说明：该图展示系统从基础未编码到最终增强版的 BER 演进过程，重点说明每一步模块升级带来的总体误码率下降。

## evolution_ber_heatmap.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\evolution_ber_heatmap.png`
- 说明：该图把阶段演进结果压缩为热力图，颜色越冷表示 BER 越低，可直观看出不同阶段在各个 SNR 区间的性能层级。

## evolution_module_gain_bar.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\evolution_module_gain_bar.png`
- 说明：该图以目标 BER 为参照，统计相邻阶段之间所需 SNR 的下降量，用来量化各模块的贡献来源。

## evolution_tradeoff.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\evolution_tradeoff.png`
- 说明：横轴使用平均单点仿真时间刻画复杂度成本，纵轴使用参考 SNR 下的 BER 刻画性能，展示工程收益与开销之间的折中。

## evolution_route_map.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\evolution_route_map.png`
- 说明：该图以路线图方式梳理每个阶段新增的关键模块、工程工作量和系统定位，适合用于报告中的方案演进说明。

## evolution_radar.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\evolution_radar.png`
- 说明：该图为归一化综合评分，既利用仿真数据，也结合工程复杂度与能力覆盖度，用于对比基础版、中间版与最终版的整体取舍。

## coding_ber_waterfall.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\coding_ber_waterfall.png`
- 说明：该图对比未编码、卷积码硬判决、卷积码软判决和 NR-LDPC 的 BER 曲线，用于突出编码链升级带来的瀑布区左移。

## coding_bler_curve.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\coding_bler_curve.png`
- 说明：该图从块错误率角度观察不同编码方案的稳定性差异，尤其适合解释最终系统在整帧层面的收益。

## detector_ber_vs_snr.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\detector_ber_vs_snr.png`
- 说明：该图比较 ZF 与 MMSE 在 LS 和 LMMSE2D 两种估计器条件下的 BER，说明检测器与估计器之间的耦合关系。

## detector_bler_vs_snr.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\detector_bler_vs_snr.png`
- 说明：该图以 BLER 观察检测器差异，能更清楚地体现 MMSE 在低中 SNR 区域对整帧可靠性的帮助。

## detector_constellation_panels.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\detector_constellation_panels.png`
- 说明：四连图依次给出均衡前、LS+ZF、LS+MMSE 和 LMMSE2D+MMSE 的星座散点，用于直观看出均衡和信道估计增强对散点收敛效果的影响。

## estimation_nmse_curve.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\estimation_nmse_curve.png`
- 说明：该图定量比较 Ideal CSI、LS 和 LMMSE2D 的信道估计误差，说明增强估计器是否真正提高了 CSI 质量。

## estimation_ber_vs_snr.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\estimation_ber_vs_snr.png`
- 说明：该图把信道估计误差传递到最终 BER，观察 CSI 质量如何影响检测与译码效果。

## estimation_bler_vs_snr.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\estimation_bler_vs_snr.png`
- 说明：该图用于说明信道估计器变化对整帧可靠性的影响，特别适合和 BER 曲线联合解释。

## estimation_channel_heatmaps.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\estimation_channel_heatmaps.png`
- 说明：该图展示真实信道、LS 估计、LMMSE2D 估计以及误差图，用于解释 LMMSE2D 的优势不仅体现在 BER，也体现在二维结构恢复更平滑。

## channel_model_ber_vs_snr.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\channel_model_ber_vs_snr.png`
- 说明：该图对比 AWGN、平坦 Rayleigh 和频率选择性多径 Rayleigh/TDL-C 的 BER，展示信道复杂度提升对系统性能的冲击。

## channel_model_nmse_vs_snr.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\channel_model_nmse_vs_snr.png`
- 说明：该图用于观察不同信道模型下信道估计难度的变化，必要时可作为 BER 差异的直接解释。

## ideal_fix_ber_vs_snr.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\ideal_fix_ber_vs_snr.png`
- 说明：该图展示 Ideal CSI 修复前后的曲线差异，修复后曲线应重新回到理论上界参考的位置。

## ideal_fix_bler_vs_snr.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\ideal_fix_bler_vs_snr.png`
- 说明：该图从块错误率角度验证 Ideal CSI 修复是否改善了整帧译码稳定性。

## robustness_ber_sensitivity.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\robustness_ber_sensitivity.png`
- 说明：该图比较导频间隔、多径时延扩展和终端速度变化时的 BER，用于识别最终增强系统对关键物理参数的敏感方向。

## robustness_nmse_sensitivity.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\robustness_nmse_sensitivity.png`
- 说明：该图比较相同参数变化下的 NMSE，从 CSI 质量角度解释 BER 变化的原因。

## repeatability_ber_boxplot.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\repeatability_ber_boxplot.png`
- 说明：该图对同一 SNR 下多次 Monte Carlo 仿真的 BER 进行箱线统计，用于展示结果离散度和偶发波动。

## repeatability_bler_boxplot.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\repeatability_bler_boxplot.png`
- 说明：该图从块错误率角度展示多次独立仿真结果的稳定性。

## repeatability_nmse_errorbar.png

- 文件：`D:\data\communication\大三下\通信系统仿真\results\experiment_suite_full\figures\repeatability_nmse_errorbar.png`
- 说明：该图给出同一 SNR 下 NMSE 的均值与标准差，用于衡量估计质量波动范围。

