function varargout = run_presentation_suite(mode, resultRoot)
if nargin < 1 || isempty(mode)
    mode = "quick";
end
if nargin < 2
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("run_all", mode, resultRoot);
end
