
function [txGrid, meta] = build_tx_grid(txSymbols, cfg, mask, pilotTx1, pilotTx2, dataMask)
Nfft = cfg.ofdm.Nfft;
numSym = cfg.ofdm.numSym;
nTx = cfg.tx.nTx;
assert(nTx == 2, '当前实现固定 2 发');

numPairs = numSym / 2;
txGrid = complex(zeros(Nfft, numSym, nTx));

% 导频：两个发射天线在不同子载波上发导频，避免相互污染
if cfg.pilot.enable
    txGrid(:,:,1) = txGrid(:,:,1) + cfg.pilot.value * pilotTx1;
    txGrid(:,:,2) = txGrid(:,:,2) + cfg.pilot.value * pilotTx2;
end

idx = 1;
for p = 1:numPairs
    s1 = 2*p - 1;
    s2 = 2*p;
    for k = 1:Nfft
        if ~dataMask(k)
            continue;
        end
        d1 = txSymbols(idx); 
        d2 = txSymbols(idx + 1);

        % 总发射功率归一化：两个天线各占一半
        txGrid(k, s1, 1) = d1 / sqrt(2);
        txGrid(k, s1, 2) = d2 / sqrt(2);
        txGrid(k, s2, 1) = -conj(d2) / sqrt(2);
        txGrid(k, s2, 2) =  conj(d1) / sqrt(2);

        idx = idx + 2;
    end
end

meta.numUsedSymbols = idx - 1;
end
