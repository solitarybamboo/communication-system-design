function [pilotTx1, pilotTx2, pilotMaskTx1, pilotMaskTx2] = insert_pilots(cfg, numSym)

if nargin < 2
    numSym = cfg.numOFDMSymbols;
end

pilotTx1 = zeros(cfg.Nfft, numSym);
pilotTx2 = zeros(cfg.Nfft, numSym);
pilotMaskTx1 = false(cfg.Nfft, numSym);
pilotMaskTx2 = false(cfg.Nfft, numSym);

pilotSeqBase = ((-1) .^ (0:numel(cfg.pilotIdx) - 1)).';

for symIdx = 1:numSym
    pilotSeq = pilotSeqBase .* exp(1j * pi / 2 * mod(symIdx - 1, 4));
    if mod(symIdx, 2) == 1
        pilotTx1(cfg.pilotIdx, symIdx) = cfg.pilot.value * pilotSeq;
        pilotMaskTx1(cfg.pilotIdx, symIdx) = true;
    else
        pilotTx2(cfg.pilotIdx, symIdx) = cfg.pilot.value * pilotSeq;
        pilotMaskTx2(cfg.pilotIdx, symIdx) = true;
    end
end

end
