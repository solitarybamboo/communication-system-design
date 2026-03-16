function bits_hat = bpsk_demod(symbols)
% 实部大于0判1，否则判0
bits_hat = real(symbols) > 0;
bits_hat = bits_hat(:);
end