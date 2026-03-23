
function H = generate_freq_selective_channel(cfg)
Nfft = cfg.ofdm.Nfft;
numSym = cfg.ofdm.numSym;
nTx = cfg.tx.nTx;
nRx = cfg.rx.nRx;
L = cfg.channel.numTaps;

pdp = 10.^(cfg.channel.pdpDb(:) / 10);
pdp = pdp / sum(pdp);
if numel(pdp) < L
    pdp = [pdp; zeros(L-numel(pdp),1)];
elseif numel(pdp) > L
    pdp = pdp(1:L);
    pdp = pdp / sum(pdp);
end

fd = cfg.channel.dopplerHz;
Ts = cfg.channel.symDuration;
rho = besselj(0, 2*pi*fd*Ts);
if ~isfinite(rho)
    rho = 0.95;
end
rho = min(max(real(rho), 0), 0.999);

H = complex(zeros(Nfft, numSym, nRx, nTx));

for r = 1:nRx
    for t = 1:nTx
        taps = complex(zeros(L, numSym));
        taps(:,1) = (randn(L,1) + 1j*randn(L,1)) .* sqrt(pdp/2/nTx);
        for s = 2:numSym
            innov = (randn(L,1) + 1j*randn(L,1)) .* sqrt(pdp/2/nTx);
            taps(:,s) = rho * taps(:,s-1) + sqrt(1-rho^2) * innov;
        end

        for s = 1:numSym
            H(:,s,r,t) = fft([taps(:,s); zeros(Nfft-L,1)]);
        end
    end
end
end
