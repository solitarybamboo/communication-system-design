# 汇报图说明

下面按图说明每张关键图适合讲什么、怎么看、该强调哪组数据。

## detector_dumbbell

- 看法：哑铃图横向看同一 SNR 点下 ZF 与 MMSE 的距离，距离越大说明 MMSE 优势越明显。
- 讲解重点：在 `0 dB` 时，LS 条件下 MMSE 大约降低 `20.6%` BER，LMMSE2D 条件下大约降低 `0.0%` BER。

## detector_constellation_panel

- 看法：四联星座图最适合直观说明“估计器 + 检测器”联合作用，散点越集中说明接收端恢复越稳定。
- 讲解重点：从均衡前到 LMMSE2D + MMSE，点云逐步收敛，这是曲线收益的视觉证据。

