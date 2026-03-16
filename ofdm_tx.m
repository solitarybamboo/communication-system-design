function tx_sig = ofdm_tx(freq_sym, Nfft, cpLen)
% IFFT
time_sym = ifft(freq_sym, Nfft, 1);

% 加CP
cp = time_sym(end-cpLen+1:end, :);
tx_sig = [cp; time_sym];

% 串行化
tx_sig = tx_sig(:);
end