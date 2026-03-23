function varargout = plot_heatmap_channel(resultRoot)
if nargin < 1
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("plot_item", "channel_heatmap_panel", resultRoot);
end
