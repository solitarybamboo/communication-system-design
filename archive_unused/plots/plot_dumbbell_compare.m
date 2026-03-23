function varargout = plot_dumbbell_compare(resultRoot, scope)
if nargin < 1
    resultRoot = "";
end
if nargin < 2 || isempty(scope)
    scope = "detector";
end

switch lower(string(scope))
    case "nmse"
        plotName = "estimation_nmse_dumbbell";
    otherwise
        plotName = "detector_dumbbell";
end

[varargout{1:nargout}] = presentation_report_suite("plot_item", plotName, resultRoot);
end
