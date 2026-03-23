
function plot_example_csi(resultCell, saveName)
% 优先画 LS 与 LMMSE2D 的 CSI 幅度图和误差图
lsIdx = [];
lmIdx = [];
for i = 1:numel(resultCell)
    if strcmpi(resultCell{i}.cfg.rx.csiType, 'LS')
        lsIdx = i;
    elseif strcmpi(resultCell{i}.cfg.rx.csiType, 'LMMSE2D')
        lmIdx = i;
    end
end
if isempty(lsIdx) || isempty(lmIdx)
    return;
end

A = resultCell{lsIdx}.exampleCSI;
B = resultCell{lmIdx}.exampleCSI;

figure('Color','w','Position',[80 60 1200 680]);
subplot(2,3,1); imagesc(abs(A.Htrue)); colorbar; title('True CSI |H|'); xlabel('OFDM symbol'); ylabel('Subcarrier');
subplot(2,3,2); imagesc(abs(A.Hhat));  colorbar; title('LS Estimated |H|'); xlabel('OFDM symbol'); ylabel('Subcarrier');
subplot(2,3,3); imagesc(A.err);        colorbar; title('LS Error |H_{LS}-H|'); xlabel('OFDM symbol'); ylabel('Subcarrier');
subplot(2,3,4); imagesc(abs(B.Htrue)); colorbar; title('True CSI |H|'); xlabel('OFDM symbol'); ylabel('Subcarrier');
subplot(2,3,5); imagesc(abs(B.Hhat));  colorbar; title('LMMSE2D Estimated |H|'); xlabel('OFDM symbol'); ylabel('Subcarrier');
subplot(2,3,6); imagesc(B.err);        colorbar; title('LMMSE2D Error |H_{LMMSE2D}-H|'); xlabel('OFDM symbol'); ylabel('Subcarrier');
exportgraphics(gcf, fullfile('results', saveName), 'Resolution', 200);
end
