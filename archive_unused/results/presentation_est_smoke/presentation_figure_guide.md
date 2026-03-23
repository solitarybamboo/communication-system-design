# 汇报图说明

下面按图说明每张关键图适合讲什么、怎么看、该强调哪组数据。

## estimation_nmse_curve / estimation_nmse_dumbbell

- 看法：NMSE 曲线说明估计误差随 SNR 下降，哑铃图则把 LS 与 LMMSE2D 的差值钉在关键 SNR 点上。
- 讲解重点：在 `5 dB` 时，LMMSE2D 相对 LS 的 NMSE 下降约 `52.0%`。

## channel_heatmap_panel

- 看法：热力图四联图把真值、LS、LMMSE2D 和误差图放在一起，是解释“为什么 BER 变好”的最好证据。
- 讲解重点：强调 LMMSE2D 不只是数值变小，而是二维结构恢复更平滑、误差块更少。

