function result = sim_mimo_stbc_ofdm(cfg, snr_dB, simMode)

if nargin < 3 || isempty(simMode)
    simMode = struct('codec', 'nrldpc', 'coded', true, 'interleaved', true, ...
        'soft', true, 'csiMode', cfg.csiMode, 'detector', cfg.detectorMode, ...
        'llrMode', cfg.llr.mode);
end

totalErrors = 0;
totalBits = 0;
blockErrors = 0;
totalBlocks = 0;
nmseNumerator = 0;
nmseDenominator = 0;
frameCount = 0;
captureTrace = should_capture_debug(cfg);
debugTrace = struct();
debugCaptured = false;
simTimer = tic;

while frameCount < cfg.maxFrames && ...
        (totalErrors < cfg.minErrorBits || blockErrors < cfg.minBlockErrors)

    frameCount = frameCount + 1;
    [txBits, txGrid1, txGrid2, meta] = build_tx_frame(cfg, simMode, frameCount);

    tx1 = ofdm_tx(txGrid1, cfg.Nfft, cfg.cpLen);
    tx2 = ofdm_tx(txGrid2, cfg.Nfft, cfg.cpLen);

    [rx1, rx2, Htrue, noiseVarFreq, chanMeta] = channel_mimo_ofdm(tx1, tx2, cfg, snr_dB);

    rxGrid1 = ofdm_rx(rx1, cfg.Nfft, cfg.cpLen);
    rxGrid2 = ofdm_rx(rx2, cfg.Nfft, cfg.cpLen);

    Hls = [];
    lsInfo = struct();
    switch lower(simMode.csiMode)
        case 'ideal'
            Hhat = Htrue;
            frameNmse = 0;
        case {'ideal-legacy', 'ideal_legacy', 'legacy-ideal', 'legacy_ideal'}
            Hhat = emulate_legacy_ideal_csi(Htrue, cfg);
            frameNmse = channel_nmse(Hhat, Htrue);
        case 'ls'
            [Hls, lsInfo] = estimate_channel_ls(rxGrid1, rxGrid2, txGrid1, txGrid2, cfg);
            Hhat = Hls;
            frameNmse = channel_nmse(Hhat, Htrue);
        otherwise
            [Hls, lsInfo] = estimate_channel_ls(rxGrid1, rxGrid2, txGrid1, txGrid2, cfg);
            Hhat = estimate_channel_lmmse2d(Hls, lsInfo, cfg, noiseVarFreq);
            frameNmse = channel_nmse(Hhat, Htrue);
    end

    [symHat, postSINR, eqNoiseVar] = detect_data_stream(rxGrid1, rxGrid2, Hhat, noiseVarFreq, cfg, simMode);

    switch lower(resolve_codec(simMode))
        case 'none'
            bitsHat = int8(bpsk_demod(symHat));
            bitsHat = bitsHat(1:numel(txBits));
            blockError = any(bitsHat ~= txBits);

        case 'conv'
            if simMode.soft
                llr = calc_llr_bpsk(symHat, postSINR, eqNoiseVar, resolve_llr_mode(simMode));
                if simMode.interleaved
                    llr = deinterleave_bits(llr, meta.interleaverPattern);
                end
                codedBitsHat = quantize_llr_for_viterbi(llr, cfg.nsoft);
                bitsHat = vitdec(codedBitsHat, cfg.trellis, cfg.tblen, 'trunc', 'soft', cfg.nsoft);
            else
                codedBitsHat = int8(bpsk_demod(symHat));
                if simMode.interleaved
                    codedBitsHat = deinterleave_bits(codedBitsHat, meta.interleaverPattern);
                end
                bitsHat = vitdec(codedBitsHat, cfg.trellis, cfg.tblen, 'trunc', 'hard');
            end
            bitsHat = int8(bitsHat(1:numel(txBits)));
            blockError = any(bitsHat ~= txBits);

        otherwise
            llr = calc_llr_bpsk(symHat, postSINR, eqNoiseVar, resolve_llr_mode(simMode));
            if simMode.interleaved
                llr = deinterleave_bits(llr, meta.interleaverPattern);
            end
            [bitsHat, blockError] = nrldpc_decode_frame(llr, meta.codecMeta, cfg);
            bitsHat = int8(bitsHat(1:numel(txBits)));
            blockError = blockError || any(bitsHat ~= txBits);
    end

    if captureTrace && ~debugCaptured
        debugTrace = build_debug_trace(cfg, snr_dB, simMode, meta, ...
            txGrid1, txGrid2, rxGrid1, rxGrid2, Htrue, Hls, Hhat, ...
            symHat, postSINR, eqNoiseVar, noiseVarFreq, chanMeta, txBits, bitsHat);
        debugCaptured = true;
    end

    totalErrors = totalErrors + sum(bitsHat ~= txBits);
    totalBits = totalBits + numel(txBits);
    totalBlocks = totalBlocks + 1;
    blockErrors = blockErrors + double(blockError);
    nmseNumerator = nmseNumerator + frameNmse;
    nmseDenominator = nmseDenominator + 1;
end

result = struct();
result.ber = totalErrors / max(totalBits, 1);
result.bler = blockErrors / max(totalBlocks, 1);
result.nmse = nmseNumerator / max(nmseDenominator, 1);
result.frames = frameCount;
result.runtimeSec = toc(simTimer);
if debugCaptured
    result.debug = debugTrace;
end

end

function [txBits, txGrid1, txGrid2, meta] = build_tx_frame(cfg, simMode, frameIdx)
codec = resolve_codec(simMode);

switch lower(codec)
    case 'none'
        txBits = int8(randi([0 1], cfg.infoBitsPerFrameUncoded, 1));
        codedBits = txBits;
        codecMeta = struct('transportBlockSize', numel(txBits), 'fallbackUsed', false);

    case 'conv'
        txBits = int8(randi([0 1], cfg.infoBitsPerFrameCoded, 1));
        codedBits = int8(convenc(double(txBits), cfg.trellis));
        codecMeta = struct('transportBlockSize', numel(txBits), 'fallbackUsed', false);

    otherwise
        txBits = int8(randi([0 1], cfg.ldpc.transportBlockSize, 1));
        [codedBits, codecMeta] = nrldpc_encode_frame(txBits, cfg);
end

codedBits = int8(codedBits(:));
if numel(codedBits) < cfg.codedBitsPerFrame
    codedBits(end + 1:cfg.codedBitsPerFrame, 1) = 0;
elseif numel(codedBits) > cfg.codedBitsPerFrame
    codedBits = codedBits(1:cfg.codedBitsPerFrame);
end

if simMode.interleaved
    rng(cfg.seed + frameIdx);
    [codedBitsInterleaved, pattern] = interleave_bits(double(codedBits));
    codedBits = int8(codedBitsInterleaved);
else
    pattern = [];
end

modSymbols = bpsk_mod(double(codedBits));
modSymbols = modSymbols(:);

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

meta = struct();
meta.interleaverPattern = pattern;
meta.codecMeta = codecMeta;
meta.txGrid1 = txGrid1;
meta.txGrid2 = txGrid2;
meta.txSymbols = modSymbols;

end

function [symHat, postSINR, eqNoiseVar] = detect_data_stream(rxGrid1, rxGrid2, Hhat, noiseVarFreq, cfg, simMode)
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

        [symPairHat, sinrPair, eqVarPair] = alamouti_decode_2rx( ...
            y11, y12, y21, y22, H1, H2, noiseVarFreq, simMode.detector);

        % Keep detector output ordering consistent with build_tx_frame():
        % first all s1 data tones of the Alamouti pair, then all s2 tones.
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

end

function codec = resolve_codec(simMode)
if isfield(simMode, 'codec')
    codec = simMode.codec;
elseif isfield(simMode, 'coded') && simMode.coded
    codec = 'conv';
else
    codec = 'none';
end
end

function llrMode = resolve_llr_mode(simMode)
if isfield(simMode, 'llrMode')
    llrMode = simMode.llrMode;
else
    llrMode = 'approx';
end
end

function nmse = channel_nmse(Hhat, Htrue)
errorPower = sum(abs(Hhat(:) - Htrue(:)).^2);
referencePower = sum(abs(Htrue(:)).^2);
nmse = errorPower / max(referencePower, eps);
end

function captureTrace = should_capture_debug(cfg)
captureTrace = isfield(cfg, 'debug') && isfield(cfg.debug, 'captureFrame') && cfg.debug.captureFrame;
end

function Hlegacy = emulate_legacy_ideal_csi(Htrue, cfg)
shiftVec = [0 0 1 1];
if isfield(cfg, 'debug') && isfield(cfg.debug, 'legacyIdealShift') && numel(cfg.debug.legacyIdealShift) == 4
    shiftVec = cfg.debug.legacyIdealShift;
end
Hlegacy = circshift(Htrue, shiftVec);
end

function debugTrace = build_debug_trace(cfg, snr_dB, simMode, meta, ...
    txGrid1, txGrid2, rxGrid1, rxGrid2, Htrue, Hls, Hhat, ...
    symHat, postSINR, eqNoiseVar, noiseVarFreq, chanMeta, txBits, bitsHat)
debugTrace = struct();
debugTrace.snr_dB = snr_dB;
debugTrace.caseName = resolve_case_name(simMode);
debugTrace.codec = resolve_codec(simMode);
debugTrace.csiMode = simMode.csiMode;
debugTrace.detector = simMode.detector;
debugTrace.txBits = txBits;
debugTrace.rxBits = bitsHat;
debugTrace.txGrid1 = txGrid1;
debugTrace.txGrid2 = txGrid2;
debugTrace.rxGrid1 = rxGrid1;
debugTrace.rxGrid2 = rxGrid2;
debugTrace.txSymbols = meta.txSymbols;
debugTrace.preEqSymbols = rxGrid1(cfg.dataIdx, :);
debugTrace.Htrue = Htrue;
debugTrace.Hls = Hls;
debugTrace.Hhat = Hhat;
debugTrace.symHat = symHat;
debugTrace.postSINR = postSINR;
debugTrace.eqNoiseVar = eqNoiseVar;
debugTrace.noiseVarFreq = noiseVarFreq;
debugTrace.interleaverPattern = meta.interleaverPattern;
debugTrace.codecMeta = meta.codecMeta;
debugTrace.dataIdx = cfg.dataIdx;
debugTrace.pilotIdx = cfg.pilotIdx;
debugTrace.chanMeta = chanMeta;
end

function caseName = resolve_case_name(simMode)
if isfield(simMode, 'name')
    caseName = simMode.name;
else
    caseName = 'UnnamedCase';
end
end
