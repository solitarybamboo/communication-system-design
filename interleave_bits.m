function [bitsOut, pattern] = interleave_bits(bitsIn)

pattern = randperm(numel(bitsIn));
bitsOut = bitsIn(pattern);
bitsOut = bitsOut(:);

end
