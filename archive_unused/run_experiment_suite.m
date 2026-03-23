function varargout = run_experiment_suite(mode, resultRoot)
if nargin < 1 || isempty(mode)
    mode = 'fast';
end
if nargin < 2
    resultRoot = '';
end

[varargout{1:nargout}] = experiment_suite_core('run_all', mode, resultRoot);
end
