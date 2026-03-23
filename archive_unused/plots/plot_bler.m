function varargout = plot_bler(resultRoot, scope)
if nargin < 1
    resultRoot = "";
end
if nargin < 2 || isempty(scope)
    scope = "coding";
end

switch lower(string(scope))
    case "detector"
        plotName = "detector_bler_curve";
    case "estimation"
        plotName = "estimation_bler_curve";
    otherwise
        plotName = "coding_bler_curve";
end

[varargout{1:nargout}] = presentation_report_suite("plot_item", plotName, resultRoot);
end
