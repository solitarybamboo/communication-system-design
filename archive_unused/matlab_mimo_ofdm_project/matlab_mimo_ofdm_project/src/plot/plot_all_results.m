
function plot_all_results(mainResults, estResults, detResults, codeResults)
plot_curve_group(mainResults, '五阶段总演进', 'main_stage_ber_bler_nmse.png');
plot_curve_group(estResults, '估计器对比', 'estimator_compare.png');
plot_curve_group(detResults, '检测器对比', 'detector_compare.png');
plot_curve_group(codeResults, '编码对比', 'coding_compare.png');
plot_detector_heatmap(detResults, 'detector_heatmap.png');
plot_example_csi(estResults, 'csi_maps.png');
end
