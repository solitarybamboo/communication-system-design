function coverage = check_snr_coverage(routeResults, frameworkCfg)
snrDb = routeResults(1).snrDb(:).';
numRoute = numel(routeResults);
leftMask = false(numRoute, 1);
rightMask = false(numRoute, 1);
transitionMask = false(numRoute, 1);
zeroTailMask = false(numRoute, 1);

for i = 1:numRoute
    berVals = routeResults(i).ber(:).';
    blerVals = routeResults(i).bler(:).';

    leftSpan = berVals(1:min(2, end));
    leftBler = blerVals(1:min(2, end));
    rightSpan = berVals(max(1, end-1):end);
    rightBler = blerVals(max(1, end-1):end);

    leftMask(i) = all(leftSpan < frameworkCfg.snr.leftLowBer) || all(leftBler < frameworkCfg.snr.leftLowBler);
    rightMask(i) = all(rightSpan > frameworkCfg.snr.rightHighBer) || all(rightBler > frameworkCfg.snr.rightHighBler);
    transitionMask(i) = max(berVals) > frameworkCfg.snr.transitionHighBer && ...
        (min(berVals) < frameworkCfg.snr.transitionLowBer || min(blerVals) < frameworkCfg.snr.transitionLowBler);
    zeroTailMask(i) = nnz(berVals == 0) >= frameworkCfg.common.maxZeroTailPoints;
end

coverage = struct();
coverage.needLeft = nnz(leftMask) >= 1 && min(snrDb) > frameworkCfg.snr.minDb;
coverage.needRight = nnz(rightMask) >= 1 && max(snrDb) < frameworkCfg.snr.maxDb;
coverage.transitionCovered = nnz(transitionMask) >= max(2, ceil(numRoute / 2));
coverage.zeroTailHeavy = nnz(zeroTailMask) >= ceil(numRoute / 2);
coverage.leftMask = leftMask;
coverage.rightMask = rightMask;
coverage.transitionMask = transitionMask;
coverage.finalSnrDb = snrDb;

reasonParts = {};
if coverage.needLeft
    reasonParts{end + 1} = 'left edge too high'; %#ok<AGROW>
end
if coverage.needRight
    reasonParts{end + 1} = 'right edge too low'; %#ok<AGROW>
end
if ~coverage.transitionCovered
    reasonParts{end + 1} = 'transition region incomplete'; %#ok<AGROW>
end
if coverage.zeroTailHeavy
    reasonParts{end + 1} = 'too many zero-error tail points'; %#ok<AGROW>
end
if isempty(reasonParts)
    reasonParts = {'coverage looks good'};
end

coverage.reason = strjoin(reasonParts, ', ');
coverage.isSufficient = ~coverage.needLeft && ~coverage.needRight && coverage.transitionCovered;
end
