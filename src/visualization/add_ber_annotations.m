function add_ber_annotations(ax, snr_dB, ber_data, target_ber, labels, colors)
%ADD_BER_ANNOTATIONS 在BER曲线图上添加关键标注
%
% 为BER vs SNR图表添加专业标注，包括：
%   - 目标BER参考线
%   - 达到目标BER所需SNR的标注
%   - 增益标注（与基准的差异）
%
% 输入:
%   ax         - 坐标轴句柄
%   snr_dB     - SNR值数组 (1×N)
%   ber_data   - BER数据 (M×N 矩阵, 每行一条曲线)
%   target_ber - 目标BER值 (标量)
%   labels     - 各曲线的标签 (cell array)
%   colors     - 各曲线的颜色 (M×3 矩阵)
%
% 示例:
%   add_ber_annotations(gca, snr_dB, [ber_siso; ber_mimo], 1e-3, ...
%       {'SISO', 'MIMO'}, [0 0 1; 1 0 0]);
%
% 作者: 通信系统设计仿真平台改进团队
% 版本: v2.3
% 日期: 2026-03-20

if nargin < 6
    style = setup_professional_style();
    colors = style.colors(1:size(ber_data, 1), :);
end

hold(ax, 'on');

%% 添加目标BER参考线
xlims = xlim(ax);
line(ax, xlims, [target_ber target_ber], ...
    'Color', [0.5 0.5 0.5], ...
    'LineStyle', '--', ...
    'LineWidth', 1.5, ...
    'HandleVisibility', 'off');

% 在右侧标注目标BER值
text(ax, xlims(2) * 0.98, target_ber * 1.5, ...
    sprintf('目标 BER = %.0e', target_ber), ...
    'FontSize', 10, ...
    'Color', [0.4 0.4 0.4], ...
    'HorizontalAlignment', 'right', ...
    'FontWeight', 'bold');

%% 计算和标注各曲线达到目标BER的SNR
snr_targets = zeros(1, size(ber_data, 1));
num_curves = size(ber_data, 1);

for i = 1:num_curves
    ber = ber_data(i, :);
    snr_targets(i) = interp_snr_for_target_ber(snr_dB, ber, target_ber);
end

%% 添加SNR增益标注
% 找到基准（假设第一条是基准）
snr_base = snr_targets(1);

for i = 1:num_curves
    if isnan(snr_targets(i))
        continue;
    end

    % 在曲线上标注达到目标BER的点
    if snr_targets(i) >= snr_dB(1) && snr_targets(i) <= snr_dB(end)
        plot(ax, snr_targets(i), target_ber, ...
            'o', 'MarkerSize', 12, ...
            'MarkerEdgeColor', colors(i, :), ...
            'MarkerFaceColor', 'none', ...
            'LineWidth', 2, ...
            'HandleVisibility', 'off');
    end

    % 添加增益文字标注（非基准曲线）
    if i > 1 && ~isnan(snr_base) && ~isnan(snr_targets(i))
        gain = snr_base - snr_targets(i);
        if abs(gain) > 0.1  % 只标注明显的增益
            % 确定标注位置
            ann_x = snr_targets(i);
            ann_y = target_ber * 0.3^(i-1);  % 错开位置

            text(ax, ann_x, ann_y, ...
                sprintf('%s\n%.1f dB增益', labels{i}, gain), ...
                'FontSize', 9, ...
                'Color', colors(i, :), ...
                'HorizontalAlignment', 'center', ...
                'FontWeight', 'bold', ...
                'BackgroundColor', [1 1 1 0.8], ...
                'EdgeColor', colors(i, :), ...
                'Margin', 2);
        end
    end
end

end

%% 辅助函数：插值计算达到目标BER所需的SNR
function snr_target = interp_snr_for_target_ber(snr_dB, ber, target_ber)
    if all(ber > target_ber)
        snr_target = NaN;
        return;
    end
    if all(ber <= target_ber)
        snr_target = snr_dB(1);
        return;
    end

    log_ber = log10(max(ber, 1e-10));
    log_target = log10(target_ber);

    idx = find(log_ber <= log_target, 1, 'first');
    if idx == 1
        snr_target = snr_dB(1);
    else
        snr_target = interp1(log_ber(idx-1:idx), snr_dB(idx-1:idx), log_target, 'linear', 'extrap');
    end
end
