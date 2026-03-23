
function init_paths()
rootDir = fileparts(mfilename('fullpath'));
addpath(rootDir);
addpath(genpath(fullfile(rootDir, 'config')));
addpath(genpath(fullfile(rootDir, 'src')));
if ~exist('results','dir')
    mkdir('results');
end
end
