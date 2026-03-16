function freq_sym = ofdm_rx(rx_sig, Nfft, cpLen)
symLen = Nfft + cpLen;
numSym = length(rx_sig) / symLen;

rx_mat = reshape(rx_sig, symLen, numSym);
rx_mat = rx_mat(cpLen+1:end, :);
freq_sym = fft(rx_mat, Nfft, 1);
end