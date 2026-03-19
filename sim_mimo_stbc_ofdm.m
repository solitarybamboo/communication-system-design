function ber = sim_mimo_stbc_ofdm(cfg, snr_dB, simMode)

totalErrors = 0;
totalBits = 0;
frameCount = 0;

while frameCount < cfg.maxFrames && totalErrors < cfg.minErrorBits
    [txBits, txGrid1, txGrid2, meta] = build_tx_frame(cfg, simMode);

    tx1 = ofdm_tx(txGrid1, cfg.Nfft, cfg.cpLen);
    tx2 = ofdm_tx(txGrid2, cfg.Nfft, cfg.cpLen);

    [rx1, rx2, H, noiseVar] = channel_mimo_ofdm(tx1, tx2, cfg, snr_dB);

    rxGrid1 = ofdm_rx(rx1, cfg.Nfft, cfg.cpLen);
    rxGrid2 = ofdm_rx(rx2, cfg.Nfft, cfg.cpLen);

    if strcmpi(simMode.csiMode, 'ideal')
        Hhat = H;
    else
        Hhat = estimate_channel_ls(rxGrid1, rxGrid2, txGrid1, txGrid2, cfg.pilotIdx);
    end

    rxData11 = rxGrid1(cfg.dataIdx, 3);
    rxData12 = rxGrid1(cfg.dataIdx, 4);
    rxData21 = rxGrid2(cfg.dataIdx, 3);
    rxData22 = rxGrid2(cfg.dataIdx, 4);
    Hdata = Hhat(:, :, cfg.dataIdx);

    [symHat, effGain] = alamouti_decode_2rx(rxData11, rxData12, rxData21, rxData22, ...
        Hdata, noiseVar, simMode.detector);

    if simMode.coded
        codedBitsHat = recover_coded_bits(symHat, effGain, noiseVar, simMode, cfg);
        if meta.interleaved
            codedBitsHat = deinterleave_bits(codedBitsHat, meta.interleaverPattern);
        end

        if simMode.soft
            bitsHat = vitdec(codedBitsHat, cfg.trellis, cfg.tblen, 'trunc', 'soft', cfg.nsoft);
        else
            bitsHat = vitdec(codedBitsHat, cfg.trellis, cfg.tblen, 'trunc', 'hard');
        end
        bitsHat = bitsHat(1:numel(txBits));
    else
        bitsHat = bpsk_demod(symHat);
        bitsHat = bitsHat(1:numel(txBits));
    end

    totalErrors = totalErrors + sum(bitsHat ~= txBits);
    totalBits = totalBits + numel(txBits);
    frameCount = frameCount + 1;
end

ber = totalErrors / totalBits;

end

function [txBits, txGrid1, txGrid2, meta] = build_tx_frame(cfg, simMode)
if simMode.coded
    txBits = randi([0 1], cfg.infoBitsPerFrameCoded, 1);
    codedBits = convenc(txBits, cfg.trellis);
    if simMode.interleaved
        [codedBits, pattern] = interleave_bits(codedBits);
    else
        pattern = [];
    end
    modSymbols = bpsk_mod(codedBits);
else
    txBits = randi([0 1], cfg.infoBitsPerFrameUncoded, 1);
    modSymbols = bpsk_mod(txBits);
    pattern = [];
end

modSymbols = modSymbols(:);
if mod(numel(modSymbols), 2) ~= 0
    modSymbols(end + 1, 1) = 1;
end

numData = numel(cfg.dataIdx);
targetSymCount = 2 * numData;
if numel(modSymbols) < targetSymCount
    modSymbols(end + 1:targetSymCount, 1) = 1;
elseif numel(modSymbols) > targetSymCount
    modSymbols = modSymbols(1:targetSymCount);
end

s1 = modSymbols(1:2:end) / sqrt(2);
s2 = modSymbols(2:2:end) / sqrt(2);

txGrid1 = zeros(cfg.Nfft, 4);
txGrid2 = zeros(cfg.Nfft, 4);

[pilotTx1, pilotTx2] = insert_pilots(cfg);
txGrid1(:, 1) = pilotTx1(:, 1);
txGrid1(:, 2) = pilotTx1(:, 2);
txGrid2(:, 1) = pilotTx2(:, 1);
txGrid2(:, 2) = pilotTx2(:, 2);

txGrid1(cfg.dataIdx, 3) = s1;
txGrid2(cfg.dataIdx, 3) = s2;
txGrid1(cfg.dataIdx, 4) = -conj(s2);
txGrid2(cfg.dataIdx, 4) = conj(s1);

meta.interleaved = simMode.interleaved;
meta.interleaverPattern = pattern;
end

function codedBitsHat = recover_coded_bits(symHat, effGain, noiseVar, simMode, cfg)
if simMode.soft
    llr = calc_llr_bpsk(symHat, effGain, noiseVar);
    codedBitsHat = quantize_llr_for_viterbi(llr, cfg.nsoft);
else
    codedBitsHat = bpsk_demod(symHat);
end
end
