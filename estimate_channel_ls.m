function [Hhat, lsInfo] = estimate_channel_ls(rxGrid1, rxGrid2, txGrid1, txGrid2, cfg)

Nfft = size(rxGrid1, 1);
numSym = size(rxGrid1, 2);
pilotIdx = cfg.pilotIdx(:).';

rxGrid = zeros(cfg.numRx, Nfft, numSym);
rxGrid(1, :, :) = rxGrid1;
rxGrid(2, :, :) = rxGrid2;

txGrid = zeros(cfg.numTx, Nfft, numSym);
txGrid(1, :, :) = txGrid1;
txGrid(2, :, :) = txGrid2;

HpilotSparse = complex(nan(cfg.numRx, cfg.numTx, Nfft, numSym));
validMask = false(cfg.numRx, cfg.numTx, Nfft, numSym);

for symIdx = 1:numSym
    for tx = 1:cfg.numTx
        txPilot = squeeze(txGrid(tx, pilotIdx, symIdx)).';
        activePilotMask = abs(txPilot) > 0;
        if ~any(activePilotMask)
            continue;
        end

        activePilotIdx = pilotIdx(activePilotMask);
        txPilot = txPilot(activePilotMask);
        for rx = 1:cfg.numRx
            rxPilot = squeeze(rxGrid(rx, activePilotIdx, symIdx)).';
            lsValues = rxPilot ./ txPilot;
            HpilotSparse(rx, tx, activePilotIdx, symIdx) = lsValues;
            validMask(rx, tx, activePilotIdx, symIdx) = true;
        end
    end
end

Hhat = complex(zeros(cfg.numRx, cfg.numTx, Nfft, numSym));
subcarrierAxis = 1:Nfft;
symbolAxis = 1:numSym;

for rx = 1:cfg.numRx
    for tx = 1:cfg.numTx
        Hfreq = complex(nan(Nfft, numSym));

        for symIdx = 1:numSym
            activeToneMask = squeeze(validMask(rx, tx, pilotIdx, symIdx)).';
            if any(activeToneMask)
                activeIdx = pilotIdx(activeToneMask);
                pilotValues = squeeze(HpilotSparse(rx, tx, activeIdx, symIdx)).';
                Hfreq(:, symIdx) = interp1(activeIdx, pilotValues, subcarrierAxis, ...
                    cfg.estimation.freqInterp, 'extrap').';
            end
        end

        for k = 1:Nfft
            activeSym = find(~isnan(Hfreq(k, :)));
            if isempty(activeSym)
                Hhat(rx, tx, k, :) = 0;
            elseif numel(activeSym) == 1
                Hhat(rx, tx, k, :) = repmat(Hfreq(k, activeSym), 1, numSym);
            else
                Hhat(rx, tx, k, :) = interp1(activeSym, Hfreq(k, activeSym), symbolAxis, ...
                    cfg.estimation.timeInterp, 'extrap');
            end
        end
    end
end

lsInfo = struct();
lsInfo.HpilotSparse = HpilotSparse;
lsInfo.validMask = validMask;
lsInfo.pilotIdx = pilotIdx;
lsInfo.numSym = numSym;
lsInfo.Nfft = Nfft;

end
