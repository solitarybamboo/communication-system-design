function init_framework_paths(rootDir)
if nargin < 1 || isempty(rootDir)
    rootDir = fileparts(fileparts(fileparts(mfilename("fullpath"))));
end

addpath(rootDir);
addpath(genpath(fullfile(rootDir, "config")));
addpath(genpath(fullfile(rootDir, "src")));
addpath(genpath(fullfile(rootDir, "experiments")));
end
