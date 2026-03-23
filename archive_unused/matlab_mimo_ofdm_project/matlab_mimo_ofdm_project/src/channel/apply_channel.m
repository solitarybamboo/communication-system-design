
function [H, Y, noiseVar] = apply_channel(X, cfg, snrDb)
[Nfft, numSym, nTx] = size(X);
nRx = cfg.rx.nRx;
Y = complex(zeros(Nfft, numSym, nRx));
H = complex(zeros(Nfft, numSym, nRx, nTx));

switch lower(cfg.channel.model)
    case 'awgn'
        H(:) = 1 / sqrt(nTx);

    case 'flatrayleigh'
        for r = 1:nRx
            for t = 1:nTx
                h0 = (randn + 1j*randn) / sqrt(2*nTx);
                H(:,:,r,t) = h0 * ones(Nfft, numSym);
            end
        end

    case 'freqselectivemimo'
        H = generate_freq_selective_channel(cfg);

    otherwise
        error('未知信道模型');
end

sigPow = mean(abs(X(:)).^2);
noiseVar = sigPow / (10^(snrDb/10));

for r = 1:nRx
    acc = zeros(Nfft, numSym);
    for t = 1:nTx
        acc = acc + H(:,:,r,t) .* X(:,:,t);
    end
    noise = sqrt(noiseVar/2) * (randn(Nfft, numSym) + 1j*randn(Nfft, numSym));
    Y(:,:,r) = acc + noise;
end
end
