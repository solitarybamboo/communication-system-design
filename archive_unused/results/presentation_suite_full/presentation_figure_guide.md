# Presentation Figure Guide

This file explains how to present each key figure in the PPT.
Use the number first, then the trend, then the conclusion.

## stage_ber_waterfall

- Read left to right: a curve further left is better because it reaches the same BER with lower SNR.
- The dashed line marks the preferred reporting target BER 1e-02.
- The stage markers show where each stage reaches that target, so the evolution path is visible directly.
- Main message: the final stage saves 7.31 dB over Stage 1 at this BER target.

## stage_gain_bar

- This chart shows total gain of each stage relative to Stage 1 only.
- Longer bar means larger total improvement over the baseline.
- Use it to answer: after all previous upgrades are counted, how far has each stage moved the system?

## module_lollipop

- This chart shows adjacent gain only, not cumulative gain.
- Each point answers one question: how many dB did this module save compared with the immediately previous stage?
- Use it to compare Coding, Soft decoding, Receiver-chain upgrade, and Final enhancement.

## stage_waterfall_gain

- This is the cumulative gain chart.
- Each colored block adds the next module gain on top of the previous total, so the step-by-step build-up is explicit.
- Use it to tell the story: coding first, then soft decoding, then receiver-chain refinement, then final LMMSE2D plus NR-LDPC enhancement.

## coding_ber_curve / coding_bler_curve

- Compare the coding schemes at the same detector and channel estimator so the coding contribution is isolated.
- BER shows bit-level improvement and BLER shows packet-level reliability.
- Focus on the right side of the curve where Conv + Soft and NR-LDPC separate; NR-LDPC provides about 9.14 dB gain over Uncoded at the target region.

## detector_dumbbell

- Each row compares ZF and MMSE at the same SNR and same estimator.
- The wider the horizontal gap, the larger the BER difference between the two detectors.
- At 0 dB with LS, MMSE reduces BER by 0.0%.
- At 0 dB with LMMSE2D, MMSE reduces BER by 18.7%.

## detector_constellation_panel

- Read this panel as progressive clustering around the ideal BPSK points at -1 and +1.
- The four panels should move from diffuse cloud to tighter clusters, which visually matches the detector improvement story.
- Use it as the visual proof behind the BER differences in the detector plots.

## estimation_nmse_curve / estimation_nmse_dumbbell

- NMSE measures channel-estimation accuracy, so lower is better.
- The curve shows the global trend, while the dumbbell highlights the LS vs LMMSE2D gap at selected SNR points.
- At 5 dB, LMMSE2D reduces NMSE by 57.7% relative to LS.

## channel_heatmap_panel

- Compare the Ground Truth, LS, and LMMSE2D heatmaps visually.
- The final error map should look weaker and smoother than the LS mismatch, supporting the NMSE and BER results.

## complexity_scatter / complexity_runtime_bar / complexity_butterfly / complexity_3d_scatter

- These figures answer the engineering question: how much performance improvement is worth how much runtime cost?
- Use the scatter for overall tradeoff, the runtime bar for absolute cost, and the butterfly chart for side-by-side cost vs gain storytelling.
- The final scheme delivers about 5.71 dB gain, but with a higher runtime ratio, so this is the performance-cost tradeoff point.

## robustness_nmse_surface / robustness_ber_surface

- Use the 3D surfaces to show how two variables jointly affect performance, not just one-dimensional trends.
- The NMSE surface links pilot density and SNR, and the BER surface links Doppler and SNR.
- These plots support the claim that the final design is not only strong in static BER, but also robust under more realistic channel changes.

## robustness_nmse_heatmap / robustness_ber_heatmap

- Use the heatmaps as the PPT-friendly 2D companion to the 3D surfaces.
- They make the best operating region easier to point out during the oral presentation.

