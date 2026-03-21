function style = setup_professional_style()
%SETUP_PROFESSIONAL_STYLE 设置专业图表样式配置
%
% 返回统一的颜色、线型、标记等配置，用于生成一致且专业的图表。
%
% 输出:
%   style - 结构体，包含以下字段:
%     .colors     - 专业配色方案 (多条曲线)
%     .markers    - 标记符号
%     .lineWidths - 线宽配置
%     .fontSizes  - 字体大小配置
%     .gridStyle  - 网格样式
%
% 示例:
%   style = setup_professional_style();
%   plot(x, y, 'Color', style.colors(1,:), 'LineWidth', style.lineWidths.main);
%
% 作者: 通信系统设计仿真平台改进团队
% 版本: v2.3
% 日期: 2026-03-20

%% 专业配色方案 (基于科研论文常用配色)
% 配色灵感: Nature/Science/IEEE论文常用色彩
style.colors = [
    0.00, 0.45, 0.74;   % 深蓝色 - 主色调
    0.85, 0.33, 0.10;   % 橙红色 - 强对比
    0.47, 0.67, 0.19;   % 绿色 - 自然
    0.49, 0.18, 0.56;   % 紫色 - 高贵
    0.93, 0.69, 0.13;   % 金色 - 醒目
    0.30, 0.75, 0.93;   % 天蓝色 - 清新
    0.64, 0.08, 0.18;   % 暗红色 - 深沉
    0.47, 0.47, 0.47;   % 灰色 - 中性
];

% 柔和渐变色（用于区域填充等）
style.fillColors = [
    0.70, 0.85, 0.95;   % 浅蓝
    0.98, 0.80, 0.70;   % 浅橙
    0.80, 0.90, 0.70;   % 浅绿
    0.85, 0.75, 0.90;   % 浅紫
];

% 高对比方案（用于答辩投影）
style.highContrastColors = [
    0.00, 0.30, 0.65;   % 深蓝
    0.90, 0.20, 0.05;   % 鲜红
    0.00, 0.55, 0.20;   % 深绿
    0.60, 0.00, 0.60;   % 品红
];

%% 标记符号
style.markers = {'o', 's', 'd', '^', 'v', 'p', 'h', '>'};
style.markerSizes = struct('normal', 8, 'emphasis', 10, 'small', 6);

%% 线宽配置
style.lineWidths = struct(...
    'main', 2.5, ...       % 主曲线
    'secondary', 2.0, ...  % 次要曲线
    'theory', 1.8, ...     % 理论曲线
    'reference', 1.5, ...  % 参考线
    'annotation', 1.2 ...  % 标注线
);

%% 字体配置
style.fontSizes = struct(...
    'title', 16, ...       % 图标题
    'axisLabel', 14, ...   % 坐标轴标签
    'tick', 12, ...        % 刻度
    'legend', 11, ...      % 图例
    'annotation', 12, ...  % 标注文字
    'sgtitle', 18 ...      % 总标题（子图）
);

%% 图例样式
style.legendStyle = struct(...
    'fontWeight', 'normal', ...
    'box', 'on', ...
    'orientation', 'vertical' ...
);

%% 网格样式
style.gridStyle = struct(...
    'lineStyle', '-', ...
    'alpha', 0.4, ...
    'minorGrid', 'on' ...
);

%% 背景颜色
style.background = [1 1 1];  % 白色背景

%% 标注样式
style.annotation = struct(...
    'arrowColor', [0.3 0.3 0.3], ...
    'arrowHeadSize', 8, ...
    'boxBackground', [1 1 0.9], ...
    'boxEdge', [0.5 0.5 0.5] ...
);

end
