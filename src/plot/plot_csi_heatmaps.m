function plot_csi_heatmaps(csiStruct, cfg, filePath, titleText)
fig = figure("Visible", "off", "Color", "w", "Position", [90, 90, 1020, 760]);
tiledlayout(2, 2, "TileSpacing", "compact", "Padding", "compact");

nexttile;
imagesc(abs(csiStruct.Htrue));
axis xy;
title("真值 CSI");
xlabel("OFDM 符号");
ylabel("子载波");
colorbar;

nexttile;
imagesc(abs(csiStruct.Hls));
axis xy;
title("LS");
xlabel("OFDM 符号");
ylabel("子载波");
colorbar;

nexttile;
imagesc(abs(csiStruct.Hlmmse));
axis xy;
title("LMMSE2D");
xlabel("OFDM 符号");
ylabel("子载波");
colorbar;

nexttile;
imagesc(abs(csiStruct.Hlmmse - csiStruct.Htrue));
axis xy;
title("CSI 误差热图");
xlabel("OFDM 符号");
ylabel("子载波");
colorbar;

sgtitle(titleText, "FontWeight", "bold");
set(findall(fig, "-property", "FontName"), "FontName", cfg.plot.fontName);
finalize_figure_export(fig, filePath, cfg);
end
