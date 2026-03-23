function varargout = plot_ber_waterfall(resultRoot, scope)
if nargin < 1
    resultRoot = "";
end
if nargin < 2 || isempty(scope)
    scope = "stage";
end

switch lower(string(scope))
    case "coding"
        plotName = "coding_ber_curve";
    case "detector"
        plotName = "detector_ber_curve";
    case "estimation"
        plotName = "estimation_ber_curve";
    otherwise
        plotName = "stage_ber_waterfall";
end

[varargout{1:nargout}] = presentation_report_suite("plot_item", plotName, resultRoot);
end
