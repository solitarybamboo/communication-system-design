function varargout = exp_channel_est_compare(mode, resultRoot)
if nargin < 1 || isempty(mode)
    mode = "quick";
end
if nargin < 2
    resultRoot = "";
end

[varargout{1:nargout}] = presentation_report_suite("run_group", "channel_est_compare", mode, resultRoot);
end
