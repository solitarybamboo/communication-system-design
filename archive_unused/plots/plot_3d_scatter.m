function varargout = plot_3d_scatter(resultRoot)
if nargin < 1
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("plot_item", "complexity_3d_scatter", resultRoot);
end
