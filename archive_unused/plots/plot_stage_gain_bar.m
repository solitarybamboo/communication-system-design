function varargout = plot_stage_gain_bar(resultRoot)
if nargin < 1
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("plot_item", "stage_gain_bar", resultRoot);
end
