function [rx1, rx2, Hfreq, noiseVar] = channel_mimo_ofdm(tx1, tx2, cfg, snr_dB)

L = cfg.channelLen;
h11 = (randn(L, 1) + 1i * randn(L, 1)) / sqrt(2 * L);
h12 = (randn(L, 1) + 1i * randn(L, 1)) / sqrt(2 * L);
h21 = (randn(L, 1) + 1i * randn(L, 1)) / sqrt(2 * L);
h22 = (randn(L, 1) + 1i * randn(L, 1)) / sqrt(2 * L);

sig1 = filter(h11, 1, tx1) + filter(h12, 1, tx2);
sig2 = filter(h21, 1, tx1) + filter(h22, 1, tx2);

signalPower = mean(abs([sig1; sig2]).^2);
snrLinear = 10^(snr_dB / 10);
noiseVar = signalPower / snrLinear;

noise1 = sqrt(noiseVar / 2) * (randn(size(sig1)) + 1i * randn(size(sig1)));
noise2 = sqrt(noiseVar / 2) * (randn(size(sig2)) + 1i * randn(size(sig2)));

rx1 = sig1 + noise1;
rx2 = sig2 + noise2;

Hfreq = zeros(2, 2, cfg.Nfft);
Hfreq(1, 1, :) = fft(h11, cfg.Nfft);
Hfreq(1, 2, :) = fft(h12, cfg.Nfft);
Hfreq(2, 1, :) = fft(h21, cfg.Nfft);
Hfreq(2, 2, :) = fft(h22, cfg.Nfft);

end
