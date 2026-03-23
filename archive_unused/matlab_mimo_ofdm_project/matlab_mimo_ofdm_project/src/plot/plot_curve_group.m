
function plot_curve_group(resultCell, figTitle, saveName)
figure('Name',figTitle,'Color','w','Position',[100 80 1200 360]);

subplot(1,3,1); hold on; grid on;
for i = 1:numel(resultCell)
    semilogy(resultCell{i}.snrDbList, resultCell{i}.ber, '-o', 'LineWidth', 1.8, 'DisplayName', resultCell{i}.cfg.expName);
end
xlabel('SNR (dB)'); ylabel('BER'); title([figTitle ' - BER']); legend('Location','southwest');

subplot(1,3,2); hold on; grid on;
for i = 1:numel(resultCell)
    semilogy(resultCell{i}.snrDbList, resultCell{i}.bler, '-s', 'LineWidth', 1.8, 'DisplayName', resultCell{i}.cfg.expName);
end
xlabel('SNR (dB)'); ylabel('BLER'); title([figTitle ' - BLER']); legend('Location','southwest');

subplot(1,3,3); hold on; grid on;
for i = 1:numel(resultCell)
    semilogy(resultCell{i}.snrDbList, max(resultCell{i}.nmse,1e-12), '-d', 'LineWidth', 1.8, 'DisplayName', resultCell{i}.cfg.expName);
end
xlabel('SNR (dB)'); ylabel('NMSE'); title([figTitle ' - NMSE']); legend('Location','southwest');

exportgraphics(gcf, fullfile('results', saveName), 'Resolution', 200);
end
