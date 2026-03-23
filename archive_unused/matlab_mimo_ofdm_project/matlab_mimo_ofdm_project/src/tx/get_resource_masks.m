
function [mask, pilotTx1, pilotTx2, dataMask] = get_resource_masks(cfg)
Nfft = cfg.ofdm.Nfft;
numSym = cfg.ofdm.numSym;

pilotTx1 = false(Nfft, numSym);
pilotTx2 = false(Nfft, numSym);

if cfg.pilot.enable
    idx1 = cfg.pilot.offsetTx1 : cfg.pilot.spacing : Nfft;
    idx2 = cfg.pilot.offsetTx2 : cfg.pilot.spacing : Nfft;
    pilotTx1(idx1,:) = true;
    pilotTx2(idx2,:) = true;
end

mask.pilotAny = pilotTx1 | pilotTx2;
dataMask = ~any(mask.pilotAny, 2);  % 为了方便 Alamouti，所有 symbol 使用相同 data 子载波集合
mask.data = repmat(dataMask, 1, numSym);
end
