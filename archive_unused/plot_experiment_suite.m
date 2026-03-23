function varargout = plot_experiment_suite(resultRoot)
if nargin < 1
    resultRoot = fullfile(pwd, 'results', 'experiment_suite_fast');
end

[varargout{1:nargout}] = experiment_suite_core('plot_all', resultRoot);
end
