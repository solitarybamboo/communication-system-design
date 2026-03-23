function varargout = plot_module_lollipop(resultRoot)
if nargin < 1
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("plot_item", "module_lollipop", resultRoot);
end
