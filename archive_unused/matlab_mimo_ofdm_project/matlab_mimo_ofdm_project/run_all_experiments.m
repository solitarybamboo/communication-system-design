
clear; clc; close all;
init_paths();
rng(20260323);

fprintf('===== 运行五阶段主实验 =====\n');
mainResults = cell(5,1);
for stage = 1:5
    cfg = get_stage_config(stage);
    fprintf('\n[主实验] Stage %d: %s\n', stage, cfg.expName);
    mainResults{stage} = simulate_link(cfg);
end
save(fullfile('results','main_stage_results.mat'),'mainResults');
write_result_table(mainResults, fullfile('results','main_stage_results.csv'));

fprintf('\n===== 运行估计器对比实验 =====\n');
estNames = {'Ideal','LS','LMMSE2D'};
estResults = cell(numel(estNames),1);
for i = 1:numel(estNames)
    cfg = get_stage_config(5);
    cfg.expName = ['Estimator-', estNames{i}];
    cfg.rx.csiType = estNames{i};
    cfg.rx.detector = 'MMSE';
    estResults{i} = simulate_link(cfg);
end
save(fullfile('results','estimator_results.mat'),'estResults');
write_result_table(estResults, fullfile('results','estimator_results.csv'));

fprintf('\n===== 运行检测器对比实验 =====\n');
detPairs = {
    'LS','ZF';
    'LS','MMSE';
    'LMMSE2D','ZF';
    'LMMSE2D','MMSE';
};
detResults = cell(size(detPairs,1),1);
for i = 1:size(detPairs,1)
    cfg = get_stage_config(5);
    cfg.expName = sprintf('%s-%s', detPairs{i,1}, detPairs{i,2});
    cfg.rx.csiType = detPairs{i,1};
    cfg.rx.detector = detPairs{i,2};
    detResults{i} = simulate_link(cfg);
end
save(fullfile('results','detector_results.mat'),'detResults');
write_result_table(detResults, fullfile('results','detector_results.csv'));

fprintf('\n===== 运行编码对比实验 =====\n');
codeResults = cell(2,1);

cfg = get_stage_config(5);
cfg.expName = 'Conv-LMMSE2D-MMSE';
cfg.coding.type = 'conv';
codeResults{1} = simulate_link(cfg);

cfg = get_stage_config(5);
cfg.expName = 'NRLDPC-LMMSE2D-MMSE';
cfg.coding.type = 'nrldpc';
codeResults{2} = simulate_link(cfg);

save(fullfile('results','coding_results.mat'),'codeResults');
write_result_table(codeResults, fullfile('results','coding_results.csv'));

fprintf('\n===== 统一画图 =====\n');
plot_all_results(mainResults, estResults, detResults, codeResults);

fprintf('\n全部实验完成。结果已保存到 results/\n');
