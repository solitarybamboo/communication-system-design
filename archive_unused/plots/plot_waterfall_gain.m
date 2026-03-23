function varargout = plot_waterfall_gain(resultRoot)
if nargin < 1
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("plot_item", "stage_waterfall_gain", resultRoot);
end
