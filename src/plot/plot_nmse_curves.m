function plot_nmse_curves(routeResults, cfg, filePath, titleText)
nmseRoutes = routeResults(arrayfun(@(s) any(isfinite(s.nmse)), routeResults));
if isempty(nmseRoutes)
    return;
end
plot_metric_curves(nmseRoutes, cfg, filePath, titleText, "NMSE", "nmse");
end
