cfg = default_sim_config();
snr_dB = 20;
frameIdx = 1;

simMode = struct('name','Debug','codec','nrldpc','coded',true,'interleaved',true,...
    'soft',true,'csiMode','ideal','detector','mmse','llrMode','maxlog');

txBits = int8(randi([0 1], cfg.ldpc.transportBlockSize, 1));
[codedBits, codecMeta] = nrldpc_encode_frame(txBits, cfg);
rng(cfg.seed + frameIdx);
[codedInter, pattern] = interleave_bits(double(codedBits));
codedInter = int8(codedInter(:));

modSymbols = bpsk_mod(double(codedInter));
[pilotTx1, pilotTx2] = insert_pilots(cfg, cfg.numOFDMSymbols);
txGrid1 = pilotTx1;
txGrid2 = pilotTx2;

symbolPtr = 1;
for pairIdx = 1:cfg.numStbcPairs
    sym1 = 2 * pairIdx - 1;
    sym2 = 2 * pairIdx;
    s1 = modSymbols(symbolPtr:symbolPtr + cfg.numDataSubcarriers - 1);
    symbolPtr = symbolPtr + cfg.numDataSubcarriers;
    s2 = modSymbols(symbolPtr:symbolPtr + cfg.numDataSubcarriers - 1);
    symbolPtr = symbolPtr + cfg.numDataSubcarriers;

    txGrid1(cfg.dataIdx, sym1) = s1 / sqrt(2);
    txGrid2(cfg.dataIdx, sym1) = s2 / sqrt(2);
    txGrid1(cfg.dataIdx, sym2) = -conj(s2) / sqrt(2);
    txGrid2(cfg.dataIdx, sym2) = conj(s1) / sqrt(2);
end

tx1 = ofdm_tx(txGrid1, cfg.Nfft, cfg.cpLen);
tx2 = ofdm_tx(txGrid2, cfg.Nfft, cfg.cpLen);
[rx1, rx2, Htrue, noiseVarFreq] = channel_mimo_ofdm(tx1, tx2, cfg, snr_dB);
rxGrid1 = ofdm_rx(rx1, cfg.Nfft, cfg.cpLen);
rxGrid2 = ofdm_rx(rx2, cfg.Nfft, cfg.cpLen);
Hhat = Htrue;

numDetectedSymbols = 2 * cfg.numDataSubcarriers * cfg.numStbcPairs;
symHat = complex(zeros(numDetectedSymbols, 1));
postSINR = zeros(numDetectedSymbols, 1);
eqNoiseVar = zeros(numDetectedSymbols, 1);

for pairIdx = 1:cfg.numStbcPairs
    sym1 = 2 * pairIdx - 1;
    sym2 = 2 * pairIdx;
    pairBase = (pairIdx - 1) * 2 * cfg.numDataSubcarriers;
    for toneIdx = 1:cfg.numDataSubcarriers
        k = cfg.dataIdx(toneIdx);
        y11 = rxGrid1(k, sym1);
        y12 = rxGrid1(k, sym2);
        y21 = rxGrid2(k, sym1);
        y22 = rxGrid2(k, sym2);
        H1 = Hhat(:, :, k, sym1);
        H2 = Hhat(:, :, k, sym2);
        [symPairHat, sinrPair, eqVarPair] = alamouti_decode_2rx(y11, y12, y21, y22, H1, H2, noiseVarFreq, simMode.detector);

        idxS1 = pairBase + toneIdx;
        idxS2 = pairBase + cfg.numDataSubcarriers + toneIdx;
        symHat(idxS1) = symPairHat(1);
        symHat(idxS2) = symPairHat(2);
        postSINR(idxS1) = sinrPair(1);
        postSINR(idxS2) = sinrPair(2);
        eqNoiseVar(idxS1) = eqVarPair(1);
        eqNoiseVar(idxS2) = eqVarPair(2);
    end
end

hardBitsInter = int8(bpsk_demod(symHat));
fprintf('Interleaved coded BER before deinterleave: %.4f\n', mean(hardBitsInter ~= codedInter));

llrInter = calc_llr_bpsk(symHat, postSINR, eqNoiseVar, 'maxlog');
llr = deinterleave_bits(llrInter, pattern);
hardBits = int8(llr < 0);
fprintf('Deinterleaved coded BER from LLR sign: %.4f\n', mean(hardBits ~= codedBits));
fprintf('LLR stats: min=%.4f max=%.4f mean=%.4f\n', min(llr), max(llr), mean(llr));

[bitsHat, blockError, decoderInfo] = nrldpc_decode_frame(llr, codecMeta, cfg);
fprintf('Transport BER after LDPC decode: %.4f\n', mean(bitsHat ~= txBits));
disp(blockError);
disp(decoderInfo);
