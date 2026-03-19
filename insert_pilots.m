function [pilotTx1, pilotTx2] = insert_pilots(cfg)

pilotTx1 = zeros(cfg.Nfft, 2);
pilotTx2 = zeros(cfg.Nfft, 2);

pilotTx1(cfg.pilotIdx, 1) = cfg.pilotValue;
pilotTx2(cfg.pilotIdx, 2) = cfg.pilotValue;

end
