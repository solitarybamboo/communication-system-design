function tx_sig = ofdm_tx(freq_sym, Nfft, cpLen)
% freq_sym: Nfft × Ns
time_sym = ifft(freq_sym, Nfft, 1);
cp = time_sym(end-cpLen+1:end, :);
tx_sig = [cp; time_sym];
tx_sig = tx_sig(:);
end