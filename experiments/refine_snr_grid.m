function refinedSnrDb = refine_snr_grid(baseSnrDb, coarseResults, frameworkCfg)
refinedSnrDb = unique(baseSnrDb(:).', "sorted");
if numel(refinedSnrDb) >= 2
    denseSnrDb = min(refinedSnrDb):frameworkCfg.snr.stepPlot:max(refinedSnrDb);
    refinedSnrDb = unique([refinedSnrDb, denseSnrDb], "sorted");
end

for i = 1:numel(coarseResults)
    for j = 1:numel(frameworkCfg.targets.ber)
        thresholdSnr = interp_threshold_snr(coarseResults(i).snrDb, coarseResults(i).ber, frameworkCfg.targets.ber(j));
        if isfinite(thresholdSnr)
            localRange = (thresholdSnr - frameworkCfg.snr.thresholdFineSpan):frameworkCfg.snr.stepFine:(thresholdSnr + frameworkCfg.snr.thresholdFineSpan);
            refinedSnrDb = unique([refinedSnrDb, localRange], "sorted"); %#ok<AGROW>
        end
    end
end

refinedSnrDb = refinedSnrDb(refinedSnrDb >= frameworkCfg.snr.minDb & refinedSnrDb <= frameworkCfg.snr.maxDb);
refinedSnrDb = round(refinedSnrDb, 4);
end
