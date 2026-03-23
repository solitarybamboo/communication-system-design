function check_project_toolboxes()
clc; clear;

fprintf('===============================================\n');
fprintf(' MATLAB 项目环境自检：MIMO-OFDM 五阶段实验框架\n');
fprintf('===============================================\n\n');

%% 1) 定义要检查的工具箱和关键函数
toolboxes = {
    struct( ...
        'name', 'MATLAB', ...
        'license_feature', 'MATLAB', ...
        'required', true, ...
        'used_for', '基础数值计算、FFT/IFFT、矩阵运算、画图', ...
        'functions', {{'fft','ifft','randn','interp2','imagesc','writetable'}} ...
    ), ...
    struct( ...
        'name', 'Communications Toolbox', ...
        'license_feature', 'Communications_Toolbox', ...
        'required', true, ...
        'used_for', '卷积码、Viterbi、BER工具、通信链路模块', ...
        'functions', {{'poly2trellis','convenc','vitdec','awgn','berawgn'}} ...
    ), ...
    struct( ...
        'name', '5G Toolbox', ...
        'license_feature', '5G_Toolbox', ...
        'required', false, ...
        'used_for', 'Stage 5 的官方 NR-LDPC 编码/译码', ...
        'functions', {{'nrLDPCEncode','nrLDPCDecode','nrRateMatchLDPC','nrRateRecoverLDPC'}} ...
    )
};

%% 2) 显示 MATLAB 版本与已安装产品
fprintf('【MATLAB 版本信息】\n');
v = ver;
for i = 1:numel(v)
    fprintf('  - %s %s\n', v(i).Name, v(i).Version);
end
fprintf('\n');

%% 3) 逐个检查工具箱
results = struct([]);
for i = 1:numel(toolboxes)
    tb = toolboxes{i};

    fprintf('-----------------------------------------------\n');
    fprintf('检查工具箱：%s\n', tb.name);
    fprintf('用途：%s\n', tb.used_for);

    % 许可证检查
    lic_test = safe_license_test(tb.license_feature);
    lic_checkout = safe_license_checkout(tb.license_feature);

    fprintf('license(''test'',''%s'')     = %d\n', tb.license_feature, lic_test);
    fprintf('license(''checkout'',''%s'') = %d\n', tb.license_feature, lic_checkout);

    % 关键函数检查
    func_exist = false(size(tb.functions));
    func_paths = cell(size(tb.functions));

    for j = 1:numel(tb.functions)
        fname = tb.functions{j};
        func_exist(j) = (exist(fname, 'file') ~= 0);
        p = which(fname);
        if isempty(p)
            p = '[未找到]';
        end
        func_paths{j} = p;

        fprintf('  函数 %-20s | exist = %-2d | path = %s\n', ...
            fname, exist(fname, 'file'), p);
    end

    % 是否可认为“可用”
    % 原则：至少关键函数都能找到 + 许可证 test/checkout 至少一个通过
    found_all_funcs = all(func_exist);
    license_ok = (lic_test == 1) || (lic_checkout == 1);

    if strcmp(tb.name, 'MATLAB')
        usable = found_all_funcs;  % MATLAB 基础一般不靠单独 toolbox checkout
    else
        usable = found_all_funcs && license_ok;
    end

    fprintf('=> 关键函数是否全找到：%s\n', yesno(found_all_funcs));
    fprintf('=> 当前是否可正常使用：%s\n\n', yesno(usable));

    results(i).name = tb.name;
    results(i).required = tb.required;
    results(i).found_all_funcs = found_all_funcs;
    results(i).license_test = lic_test;
    results(i).license_checkout = lic_checkout;
    results(i).usable = usable;
end

%% 4) 按项目阶段给出结论
fprintf('===============================================\n');
fprintf(' 项目阶段可运行性判断\n');
fprintf('===============================================\n');

matlab_ok = get_usable(results, 'MATLAB');
comm_ok   = get_usable(results, 'Communications Toolbox');
g5_ok     = get_usable(results, '5G Toolbox');

stage1_ok = matlab_ok;
stage2_ok = matlab_ok && comm_ok;
stage3_ok = matlab_ok && comm_ok;
stage4_ok = matlab_ok && comm_ok;
stage5_ok = matlab_ok && comm_ok;    % 不带 NR-LDPC 的 Stage 5 基础版
stage5_nrldpc_ok = matlab_ok && comm_ok && g5_ok;

fprintf('Stage 1（基础 OFDM + Alamouti）              : %s\n', yesno(stage1_ok));
fprintf('Stage 2（卷积码 + 硬判决）                  : %s\n', yesno(stage2_ok));
fprintf('Stage 3（卷积码 + 软判决）                  : %s\n', yesno(stage3_ok));
fprintf('Stage 4（完整 2x2 STBC MIMO-OFDM）          : %s\n', yesno(stage4_ok));
fprintf('Stage 5（LMMSE2D/MMSE/BER-BLER-NMSE）       : %s\n', yesno(stage5_ok));
fprintf('Stage 5（官方 NR-LDPC 版本）                : %s\n', yesno(stage5_nrldpc_ok));

fprintf('\n');

%% 5) 给出建议
fprintf('===============================================\n');
fprintf(' 建议\n');
fprintf('===============================================\n');

if stage5_nrldpc_ok
    fprintf('你的环境可以直接跑完整五阶段，并启用官方 NR-LDPC。\n');
elseif stage5_ok
    fprintf(['你的环境可以跑完整系统框架，但 Stage 5 的 NR-LDPC 不能直接用官方函数。\n' ...
             '建议：Stage 5 暂时使用 卷积码 + LMMSE2D + MMSE + BER/BLER/NMSE。\n']);
elseif stage1_ok
    fprintf(['你至少可以跑基础 Stage 1。\n' ...
             '如果 Communications Toolbox 不可用，Stage 2-5 里的卷积码/Viterbi 需要改写或替代。\n']);
else
    fprintf('当前连基础 MATLAB 环境都不完整，先检查 MATLAB 安装与路径配置。\n');
end

fprintf('\n【额外提示】\n');
fprintf('1. 如果函数能找到，但 license=0，说明“文件在，授权不在”。\n');
fprintf('2. 这种情况下直接调用函数时通常会报 license 错误。\n');
fprintf('3. 你可以把这份检测结果发给我，我能继续帮你改项目配置。\n');

end

%% ======== 辅助函数 ========

function out = safe_license_test(feature_name)
    try
        out = license('test', feature_name);
    catch
        out = -1;
    end
end

function out = safe_license_checkout(feature_name)
    try
        out = license('checkout', feature_name);
    catch
        out = -1;
    end
end

function s = yesno(tf)
    if tf
        s = '可用';
    else
        s = '不可用';
    end
end

function tf = get_usable(results, name)
    tf = false;
    for k = 1:numel(results)
        if strcmp(results(k).name, name)
            tf = results(k).usable;
            return;
        end
    end
end