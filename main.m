%% 通信系统设计仿真平台 v2.0 - 主入口
% 运行本脚本将手动按键确认后启动全部仿真项目
%
% 包含:
%   1) 天线配置对比仿真
%   2) v2.0 功能展示仿真
%   3) 原main BER对比仿真
%1

clc; clear; close all;
init;

fprintf('\n');
fprintf('正在通过 main.m 启动全部仿真项目...\n');
fprintf('模式: 手动确认（每段演示前后按键继续）\n');
fprintf('\n');

scriptDir = fileparts(mfilename('fullpath'));
runAllPath = fullfile(scriptDir, 'run_all_demos.m');

if ~isfile(runAllPath)
	error('main:MissingRunAllDemos', '未找到 run_all_demos.m: %s', runAllPath);
end

run(runAllPath);