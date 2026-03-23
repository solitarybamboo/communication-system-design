function varargout = plot_experiment_group(groupName, resultRoot)
if nargin < 1 || isempty(groupName)
    groupName = 'evolution';
end
if nargin < 2
    resultRoot = fullfile(pwd, 'results', 'experiment_suite_fast');
end

[varargout{1:nargout}] = experiment_suite_core('plot_group', groupName, resultRoot);
end
