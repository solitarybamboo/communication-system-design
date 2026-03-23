function varargout = plot_route_map(resultRoot)
if nargin < 1
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("plot_item", "stage_route_map", resultRoot);
end
