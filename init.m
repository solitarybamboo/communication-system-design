function init(varargin)
%INIT 初始化通信系统设计仿真平台
%
% 描述:
%   将所有源代码目录添加到MATLAB路径中
%   在使用本项目前请先运行此函数
%
% 使用方法:
%   >> init          % 添加所有路径
%   >> init clear    % 清除所有路径
%
% 作者: 项目改进团队
% 日期: 2026-03-18

if nargin == 0
    action = 'add';
else
    action = varargin{1};
end

% 获取项目根目录
project_root = fileparts(mfilename('fullpath'));

% 定义需要添加的子目录
subdirs = {
    'src/modulation'    % 调制解调模块
    'src/ofdm'          % OFDM模块
    'src/alamouti'      % Alamouti编码模块
    'src/channel'       % 信道模块
    'src/coding'        % 信道编码模块
    'simulation'        % 仿真脚本
    'demos/results'     % 演示脚本
};

switch lower(action)
    case 'add'
        % 添加路径
        fprintf('正在初始化通信系统设计仿真平台...\n');
        for i = 1:length(subdirs)
            dir_path = fullfile(project_root, subdirs{i});
            if exist(dir_path, 'dir')
                addpath(dir_path);
                fprintf('  [✓] 已添加: %s\n', subdirs{i});
            else
                warning('  [×] 目录不存在: %s', subdirs{i});
            end
        end
        fprintf('初始化完成！现在可以使用所有功能模块。\n\n');
        fprintf('快速开始:\n');
        fprintf('  >> help bpsk_mod              %% 查看函数帮助\n');
        fprintf('  >> ber = sim_siso_ofdm(10000, 64, 16, 10)  %% 运行仿真\n');
        fprintf('  >> main                       %% 运行完整BER曲线仿真\n\n');

    case 'clear'
        % 清除路径
        fprintf('正在清除路径...\n');
        for i = 1:length(subdirs)
            dir_path = fullfile(project_root, subdirs{i});
            if exist(dir_path, 'dir')
                rmpath(dir_path);
                fprintf('  [✓] 已移除: %s\n', subdirs{i});
            end
        end
        fprintf('路径清除完成。\n');

    otherwise
        error('init:InvalidArgument', '无效的参数。使用 init 或 init(''clear'')');
end

end
