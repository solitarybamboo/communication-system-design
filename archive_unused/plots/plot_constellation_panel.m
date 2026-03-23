function varargout = plot_constellation_panel(resultRoot)
if nargin < 1
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("plot_item", "detector_constellation_panel", resultRoot);
end
