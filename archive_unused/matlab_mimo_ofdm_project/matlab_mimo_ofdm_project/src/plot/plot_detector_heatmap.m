
function plot_detector_heatmap(detResults, saveName)
labelsX = {'ZF','MMSE'};
labelsY = {'LS','LMMSE2D'};

% 取中间 SNR 点的 BER 作为热力图展示
M = nan(2,2);
for i = 1:numel(detResults)
    name = detResults{i}.cfg.expName;
    idxMid = ceil(numel(detResults{i}.snrDbList)/2);
    val = detResults{i}.ber(idxMid);
    if contains(name, 'LS-ZF')
        M(1,1) = val;
    elseif contains(name, 'LS-MMSE')
        M(1,2) = val;
    elseif contains(name, 'LMMSE2D-ZF')
        M(2,1) = val;
    elseif contains(name, 'LMMSE2D-MMSE')
        M(2,2) = val;
    end
end

figure('Color','w','Position',[200 200 520 420]);
imagesc(log10(M));
colorbar;
colormap('turbo');
set(gca,'XTick',1:2,'XTickLabel',labelsX,'YTick',1:2,'YTickLabel',labelsY);
title('log_{10}(BER) 热力图（中间 SNR 点）');
xlabel('检测器'); ylabel('估计器');
for i = 1:2
    for j = 1:2
        text(j, i, sprintf('%.2e', M(i,j)), 'HorizontalAlignment','center', 'Color','w', 'FontWeight','bold');
    end
end
exportgraphics(gcf, fullfile('results', saveName), 'Resolution', 200);
end
