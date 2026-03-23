function finalize_figure_export(fig, filePath, cfg)
if nargin < 3 || ~isfield(cfg, 'plot') || ~isfield(cfg.plot, 'closeAfterExport')
    closeAfterExport = false;
else
    closeAfterExport = cfg.plot.closeAfterExport;
end

axList = findall(fig, 'Type', 'axes');
for i = 1:numel(axList)
    try
        axtoolbar(axList(i), 'visible', 'off');
    catch
    end
end

exportgraphics(fig, filePath, 'Resolution', 300);
if closeAfterExport
    close(fig);
end
end
