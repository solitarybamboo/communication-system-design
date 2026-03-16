function symbols = bpsk_mod(bits)
% 0映射为-1，1映射为+1
symbols = 2*bits - 1;
symbols = symbols(:);
end