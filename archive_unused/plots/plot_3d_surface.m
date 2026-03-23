function varargout = plot_3d_surface(resultRoot, scope)
if nargin < 1
    resultRoot = "";
end
if nargin < 2 || isempty(scope)
    scope = "all";
end

switch lower(string(scope))
    case "nmse"
        presentation_report_suite("plot_item", "robustness_nmse_surface", resultRoot);
        [varargout{1:nargout}] = presentation_report_suite("plot_item", "robustness_nmse_heatmap", resultRoot);
    case "ber"
        presentation_report_suite("plot_item", "robustness_ber_surface", resultRoot);
        [varargout{1:nargout}] = presentation_report_suite("plot_item", "robustness_ber_heatmap", resultRoot);
    otherwise
        presentation_report_suite("plot_item", "robustness_nmse_surface", resultRoot);
        presentation_report_suite("plot_item", "robustness_nmse_heatmap", resultRoot);
        presentation_report_suite("plot_item", "robustness_ber_surface", resultRoot);
        [varargout{1:nargout}] = presentation_report_suite("plot_item", "robustness_ber_heatmap", resultRoot);
end
end
