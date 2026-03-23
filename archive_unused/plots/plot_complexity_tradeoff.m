function varargout = plot_complexity_tradeoff(resultRoot)
if nargin < 1
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("plot_item", "complexity_scatter", resultRoot);
end
