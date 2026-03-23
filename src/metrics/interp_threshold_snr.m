function snrValue = interp_threshold_snr(snrDb, metricCurve, targetValue)
metricCurve = metricCurve(:).';
snrDb = snrDb(:).';

validMask = isfinite(metricCurve);
if nnz(validMask) < 2
    snrValue = NaN;
    return;
end

metricCurve = metricCurve(validMask);
snrDb = snrDb(validMask);

metricForInterp = max(metricCurve, 1e-8);
crossIdx = find(metricForInterp(1:end-1) >= targetValue & metricForInterp(2:end) <= targetValue, 1, 'first');
if isempty(crossIdx)
    snrValue = NaN;
    return;
end

x1 = log10(metricForInterp(crossIdx));
x2 = log10(metricForInterp(crossIdx + 1));
y1 = snrDb(crossIdx);
y2 = snrDb(crossIdx + 1);
xt = log10(targetValue);

if abs(x2 - x1) < eps
    snrValue = mean([y1, y2]);
else
    snrValue = y1 + (xt - x1) * (y2 - y1) / (x2 - x1);
end
end
