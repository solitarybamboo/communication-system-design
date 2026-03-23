function varargout = plot_nmse(resultRoot)
if nargin < 1
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("plot_item", "estimation_nmse_curve", resultRoot);
end
