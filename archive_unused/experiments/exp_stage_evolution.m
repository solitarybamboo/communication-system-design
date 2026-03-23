function varargout = exp_stage_evolution(mode, resultRoot)
if nargin < 1 || isempty(mode)
    mode = "quick";
end
if nargin < 2
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("run_group", "stage_evolution", mode, resultRoot);
end
