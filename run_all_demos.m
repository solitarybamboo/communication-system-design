%% 通信系统设计仿真平台 v2.1 - 一键运行所有演示
%
% 本脚本依次运行所有功能演示，完整展示v2.1版本的核心改进
%
% 包含的演示:
%   1. 天线配置对比 (SISO/SIMO/MISO/MIMO)
%   2. v2.1新功能展示 (瑞利信道/信道估计/自适应量化/向量化)
%   3. 原main BER对比仿真 (Uncoded/Hard/Soft)
%
% v2.1 改进:
%   - 辅助仿真函数模块化：移至simulation目录，遵循项目规范
%   - 核心功能独立化：信道估计、软判决量化等核心功能已在src目录中
%
% 运行: run('run_all_demos.m')
%
% 预计运行时间: 约8-15分钟
%

% 作者: 通信系统设计仿真平台改进团队
% 版本: v2.1
% 日期: 2026-03-18

projectRoot = fileparts(mfilename('fullpath'));
if isempty(projectRoot)
	projectRoot = pwd;
end

run_script = @(scriptName, demoLabel) local_run_script(projectRoot, scriptName, demoLabel);

%% 打印欢迎信息
fprintf('\n');
fprintf('╔═══════════════════════════════════════════════════════════════════════════════╗\n');
fprintf('║                                                                               ║\n');
fprintf('║          通信系统设计仿真平台 v2.1 - 完整功能演示                                 ║\n');
fprintf('║                                                                               ║\n');
fprintf('║   本演示将展示以下核心功能:                                                      ║\n');
fprintf('║     1. SISO/SIMO/MISO/MIMO 天线配置BER性能对比                                  ║\n');
fprintf('║     2. 瑞利衰落信道模型与AWGN信道对比                                            ║\n');
fprintf('║     3. LS和MMSE信道估计算法性能                                                 ║\n');
fprintf('║     4. 自适应软判决量化编码增益                                                  ║\n');
fprintf('║     5. 向量化算法性能优化效果                                                    ║\n');
fprintf('║     6. 原main仿真BER对比 (Uncoded/Hard/Soft)                                    ║\n');
fprintf('║                                                                               ║\n');
fprintf('║   预计运行时间: 8-15分钟                                                         ║\n');
fprintf('║                                                                               ║\n');
fprintf('╚═══════════════════════════════════════════════════════════════════════════════╝\n');
fprintf('\n');

%% 用户确认
fprintf('按任意键开始演示，或按 Ctrl+C 取消...\n');
pause;

%% 演示1: 天线配置对比
fprintf('\n');
fprintf('╔═══════════════════════════════════════════════════════════════════════════════╗\n');
fprintf('║   演示 1/3: MIMO-OFDM 天线配置性能对比                                          ║\n');
fprintf('╚═══════════════════════════════════════════════════════════════════════════════╝\n');
fprintf('\n');

tic;
run_script('/demos/compare_antenna_configs.m', 'Demo 1');
time1 = toc;

fprintf('\n');
fprintf('  演示1完成! 耗时: %.1f 秒\n', time1);
fprintf('  按任意键继续下一个演示...\n');
pause;

%% 演示2: v2.1新功能展示
fprintf('\n');
fprintf('╔═══════════════════════════════════════════════════════════════════════════════╗\n');
fprintf('║   演示 2/3: v2.1 新功能展示 (瑞利信道/信道估计/自适应量化/向量化)                   ║\n');
fprintf('╚═══════════════════════════════════════════════════════════════════════════════╝\n');
fprintf('\n');

tic;
run_script('/demos/showcase_v2_features.m', 'Demo 2');
time2 = toc;

fprintf('\n');
fprintf('  演示2完成! 耗时: %.1f 秒\n', time2);
fprintf('  按任意键继续下一个演示...\n');
pause;

%% 演示3: 原main BER对比仿真
fprintf('\n');
fprintf('╔═══════════════════════════════════════════════════════════════════════════════╗\n');
fprintf('║   演示 3/3: 原main BER对比仿真 (Uncoded/Hard/Soft)                              ║\n');
fprintf('╚═══════════════════════════════════════════════════════════════════════════════╝\n');
fprintf('\n');

tic;
run_script('/demos/legacy_main_simulation.m', 'Demo 3');
time3 = toc;

fprintf('\n');
fprintf('  演示3完成! 耗时: %.1f 秒\n', time3);

%% 演示完成总结
fprintf('\n');
fprintf('╔═══════════════════════════════════════════════════════════════════════════════╗\n');
fprintf('║                           演示完成总结                                          ║\n');
fprintf('╠═══════════════════════════════════════════════════════════════════════════════╣\n');
fprintf('║                                                                               ║\n');
fprintf('║   已生成的结果文件:                                                             ║\n');
fprintf('║     - results/antenna_config_comparison.mat     (天线配置对比结果)              ║\n');
fprintf('║     - results/v2_features_showcase_results.mat  (v2.1功能展示结果)              ║\n');
fprintf('║     - results/legacy_main_ber_results.mat       (原main BER对比结果)            ║\n');
fprintf('║                                                                               ║\n');
fprintf('║   已生成的图表:                                                                 ║\n');
fprintf('║     - results/antenna_config_comparison.png   (天线配置对比图)                  ║\n');
fprintf('║     - results/v2_features_showcase.png        (v2.1功能展示图)                  ║\n');
fprintf('║     - results/legacy_main_ber_comparison.png  (原main BER对比图)                ║\n');
fprintf('║                                                                               ║\n');
fprintf('║   总耗时: %.1f 秒 (%.1f 分钟)                                                   ║\n', time1+time2+time3, (time1+time2+time3)/60);
fprintf('║                                                                               ║\n');
fprintf('╠═══════════════════════════════════════════════════════════════════════════════╣\n');
fprintf('║                                                                               ║\n');
fprintf('║   v2.1 版本主要改进:                                                            ║\n');
fprintf('║                                                                               ║\n');
fprintf('║   [架构优化] (v2.1 新增)                                                        ║\n');
fprintf('║     - 辅助仿真函数模块化：移至simulation目录，遵循项目规范                           ║\n');
fprintf('║     - 核心功能独立化：信道估计、软判决量化等核心功能已在src目录中                      ║\n');
fprintf('║     - 代码组织规范化：层次清晰，便于维护和扩展                                      ║\n');
fprintf('║                                                                               ║\n');
fprintf('║   [性能优化] (v2.0)                                                             ║\n');
fprintf('║     - Alamouti编解码向量化: 速度提升 3-5 倍                                      ║\n');
fprintf('║     - 仿真时间大幅缩短                                                          ║\n');
fprintf('║                                                                               ║\n');
fprintf('║   [功能扩展] (v2.0)                                                             ║\n');
fprintf('║     - 新增瑞利衰落信道模型，真实反映无线环境                                       ║\n');
fprintf('║     - 新增LS/MMSE信道估计，MMSE在低SNR时优势明显                                  ║\n');
fprintf('║     - 新增自适应软判决量化，编码增益提升0.2-0.5dB                                  ║\n');
fprintf('║                                                                               ║\n');
fprintf('║   [代码质量] (v2.0)                                                             ║\n');
fprintf('║     - 100%%函数文档覆盖                                                          ║\n');
fprintf('║     - 100%%输入验证覆盖                                                          ║\n');
fprintf('║     - 完整的API参考文档                                                         ║\n');
fprintf('║                                                                               ║\n');
fprintf('╚═══════════════════════════════════════════════════════════════════════════════╝\n');
fprintf('\n');
fprintf('感谢使用通信系统设计仿真平台 v2.1!\n');
fprintf('\n');

%% 本地辅助函数
function local_run_script(projectRoot, scriptName, demoLabel)
	scriptPath = fullfile(projectRoot, scriptName);
	if ~isfile(scriptPath)
		error('run_all_demos:MissingScript', ...
			'%s missing: %s', demoLabel, scriptPath);
	end
	try
		run(scriptPath);
	catch ME
		report = getReport(ME, 'extended', 'hyperlinks', 'off');
		error('run_all_demos:DemoFailed', ...
			'%s failed: %s\n%s', demoLabel, scriptPath, report);
	end
end
