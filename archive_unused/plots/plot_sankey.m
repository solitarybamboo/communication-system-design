function varargout = plot_sankey(resultRoot)
if nargin < 1
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("plot_item", "stage_sankey", resultRoot);
end
