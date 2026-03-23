function varargout = plot_butterfly(resultRoot)
if nargin < 1
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("plot_item", "complexity_butterfly", resultRoot);
end
