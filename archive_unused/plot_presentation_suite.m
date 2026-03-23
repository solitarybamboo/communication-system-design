function varargout = plot_presentation_suite(resultRoot)
if nargin < 1
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("plot_all", resultRoot);
end
