function Hhat = estimate_channel_lmmse2d(Hls, lsInfo, cfg, noiseVarFreq)

% Separable 2D-LMMSE smoothing:
%   1) Start from the full-grid LS estimate
%   2) Apply frequency-domain Wiener smoothing using the PDP-based
%      correlation model
%   3) Apply time-domain Wiener smoothing using the Jakes Doppler model

Nfft = lsInfo.Nfft;
numSym = lsInfo.numSym;

pathPowers = 10.^(cfg.channel.averagePathGains(:) / 10);
pathPowers = pathPowers / sum(pathPowers);
pathDelays = cfg.channel.pathDelays(:);

deltaF = cfg.sampleRate / cfg.Nfft;
Tsym = (cfg.Nfft + cfg.cpLen) / cfg.sampleRate;
fd = cfg.channel.maxDoppler;

freqCorr = zeros(Nfft, 1);
for k = 0:Nfft - 1
    freqCorr(k + 1) = sum(pathPowers .* exp(-1i * 2 * pi * deltaF * k * pathDelays));
end
Rff = toeplitz(freqCorr);

timeCorr = besselj(0, 2 * pi * fd * Tsym * (0:numSym - 1));
Rtt = toeplitz(timeCorr);

pilotPower = max(abs(cfg.pilot.value)^2, eps);
sigmaCe = noiseVarFreq / pilotPower;

lambdaF = sigmaCe + cfg.estimation.diagLoading;
lambdaT = 0.5 * sigmaCe + cfg.estimation.diagLoading;

Wf = Rff / (Rff + lambdaF * eye(Nfft));
Wt = Rtt / (Rtt + lambdaT * eye(numSym));

Hhat = complex(zeros(size(Hls)));
for rx = 1:cfg.numRx
    for tx = 1:cfg.numTx
        Htmp = squeeze(Hls(rx, tx, :, :));   % Nfft x Nsym
        Htmp = Wf * Htmp;
        Htmp = Htmp * Wt.';
        Hhat(rx, tx, :, :) = Htmp;
    end
end

end
