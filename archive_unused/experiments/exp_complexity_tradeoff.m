function varargout = exp_complexity_tradeoff(mode, resultRoot)
if nargin < 1 || isempty(mode)
    mode = "quick";
end
if nargin < 2
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("run_group", "complexity_tradeoff", mode, resultRoot);
end
