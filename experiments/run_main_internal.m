function mainInternal = run_main_internal(frameworkCfg, routeCompare)
if nargin < 1 || isempty(frameworkCfg)
    frameworkCfg = default_experiment_framework_config();
end
if nargin < 2 || isempty(routeCompare)
    routeCompare = run_route_compare(frameworkCfg);
end

routes = get_route_catalog(frameworkCfg, "main_internal");
mainResults = run_route_case(routes(1), routeCompare.mainSnrDb, frameworkCfg, "fine");
if numel(routes) > 1
    mainResults(numel(routes), 1) = mainResults;
end
for i = 2:numel(routes)
    mainResults(i) = run_route_case(routes(i), routeCompare.mainSnrDb, frameworkCfg, "fine"); %#ok<AGROW>
end

mainInternal = struct();
mainInternal.routes = mainResults;
mainInternal.metricTable = build_route_metric_table(mainResults);
save(fullfile(frameworkCfg.paths.rawDir, "main_internal_results.mat"), "mainInternal");
writetable(mainInternal.metricTable, fullfile(frameworkCfg.paths.tableDir, "main_internal_metrics.csv"));

plot_ber_curves(mainResults, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "main_internal_detector_ber.png"), ...
    "Route D ZF vs MMSE BER");
plot_bler_curves(mainResults, frameworkCfg, fullfile(frameworkCfg.paths.figureDir, "main_internal_detector_bler.png"), ...
    "Route D ZF vs MMSE BLER");

summaryLines = {
    "# 路线 D 内部拆解"
    ""
    sprintf("- 对比范围：`%s` dB", num2str(routeCompare.mainSnrDb))
    "- 阅读建议：重点看 MMSE 是否在低中 SNR 保持优势，并在高 SNR 逐渐接近 ZF。"
    ""};
write_text_file(fullfile(frameworkCfg.paths.auditDir, "main_internal_summary.md"), summaryLines);
end
