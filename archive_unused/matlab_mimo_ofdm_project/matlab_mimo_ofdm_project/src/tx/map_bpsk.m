
function sym = map_bpsk(bits)
% 0 -> +1, 1 -> -1
sym = 1 - 2*double(bits(:));
sym = complex(sym, 0);
end
