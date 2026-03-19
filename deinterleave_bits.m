function bitsOut = deinterleave_bits(bitsIn, pattern)

bitsOut = zeros(size(bitsIn));
bitsOut(pattern) = bitsIn;
bitsOut = bitsOut(:);

end
