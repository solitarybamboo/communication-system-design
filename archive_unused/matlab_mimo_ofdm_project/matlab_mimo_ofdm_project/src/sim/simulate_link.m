
function result = simulate_link(cfg)
rng(cfg.general.rngSeed);

Nfft = cfg.ofdm.Nfft;
numSym = cfg.ofdm.numSym;
nRx = cfg.rx.nRx;
snrDbList = cfg.general.snrDbList;
numFrames = cfg.general.numFrames;

[mask, pilotTx1, pilotTx2, dataMask] = get_resource_masks(cfg);
numDataCarriers = nnz(dataMask);
numPairs = numSym / 2;
codedBitCapacity = numDataCarriers * numPairs * 2; % BPSK 每个 Alamouti 对承载 2 bit

ber = zeros(size(snrDbList));
bler = zeros(size(snrDbList));
nmse = zeros(size(snrDbList));

exampleSaved = false;
exampleCSI = struct();

for isnr = 1:numel(snrDbList)
    snrDb = snrDbList(isnr);

    totalBitErr = 0;
    totalBits = 0;
    totalBlkErr = 0;
    totalBlks = 0;
    totalNmse = 0;

    for frm = 1:numFrames
        [infoBits, codedBits, metaEnc] = encode_bits(cfg, codedBitCapacity);
        [codedBitsInt, interlvState] = apply_interleaver(codedBits, cfg);
        txSymbols = map_bpsk(codedBitsInt);

        [txGrid, txMeta] = build_tx_grid(txSymbols, cfg, mask, pilotTx1, pilotTx2, dataMask);
        [Htrue, rxGrid, noiseVar] = apply_channel(txGrid, cfg, snrDb);

        switch lower(cfg.rx.csiType)
            case 'ideal'
                Hhat = Htrue;
            case 'ls'
                Hhat = estimate_csi_ls(rxGrid, txGrid, cfg, pilotTx1, pilotTx2);
            case 'lmmse2d'
                Hls = estimate_csi_ls(rxGrid, txGrid, cfg, pilotTx1, pilotTx2);
                Hhat = refine_csi_lmmse2d(Hls, cfg);
            otherwise
                error('未知 CSI 类型');
        end

        [eqSym, llrEq] = detect_alamouti(rxGrid, Hhat, noiseVar, cfg, dataMask);
        rxBitMetric = demap_bpsk(eqSym, llrEq, cfg);
        rxBitMetric = apply_deinterleaver(rxBitMetric, interlvState, cfg);
        rxInfoBits = decode_bits(rxBitMetric, cfg, metaEnc);

        useLen = min(numel(infoBits), numel(rxInfoBits));
        bitErr = sum(infoBits(1:useLen) ~= rxInfoBits(1:useLen));
        blkErr = bitErr > 0;

        totalBitErr = totalBitErr + bitErr;
        totalBits = totalBits + useLen;
        totalBlkErr = totalBlkErr + blkErr;
        totalBlks = totalBlks + 1;

        if strcmpi(cfg.rx.csiType, 'Ideal')
            frameNmse = 0;
        else
            frameNmse = mean(abs(Hhat(:) - Htrue(:)).^2) / max(mean(abs(Htrue(:)).^2), eps);
        end
        totalNmse = totalNmse + frameNmse;

        if cfg.metrics.saveExampleCSI && ~exampleSaved && frm == 1 && isnr == max(1, ceil(numel(snrDbList)/2))
            exampleSaved = true;
            exampleCSI.Htrue = Htrue(:,:,1,1);
            exampleCSI.Hhat = Hhat(:,:,1,1);
            exampleCSI.err = abs(Hhat(:,:,1,1) - Htrue(:,:,1,1));
        end
    end

    ber(isnr) = totalBitErr / max(totalBits,1);
    bler(isnr) = totalBlkErr / max(totalBlks,1);
    nmse(isnr) = totalNmse / numFrames;

    fprintf('  SNR=%4.1f dB | BER=%-10.4e | BLER=%-10.4e | NMSE=%-10.4e\n', ...
        snrDb, ber(isnr), bler(isnr), nmse(isnr));
end

result.cfg = cfg;
result.snrDbList = snrDbList;
result.ber = ber;
result.bler = bler;
result.nmse = nmse;
result.exampleCSI = exampleCSI;
result.codedBitCapacity = codedBitCapacity;
result.dataMask = dataMask;
end
