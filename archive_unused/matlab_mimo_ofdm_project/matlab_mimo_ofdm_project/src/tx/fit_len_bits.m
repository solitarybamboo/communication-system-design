
function bitsOut = fit_len_bits(bitsIn, targetLen)
bitsIn = bitsIn(:);
if numel(bitsIn) >= targetLen
    bitsOut = bitsIn(1:targetLen);
else
    bitsOut = [bitsIn; zeros(targetLen - numel(bitsIn), 1)];
end
end
