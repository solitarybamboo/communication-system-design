function varargout = run_experiment_group(groupName, mode, resultRoot)
if nargin < 1 || isempty(groupName)
    groupName = 'evolution';
end
if nargin < 2 || isempty(mode)
    mode = 'fast';
end
if nargin < 3
    resultRoot = '';
end

[varargout{1:nargout}] = experiment_suite_core('run_group', groupName, mode, resultRoot);
end
