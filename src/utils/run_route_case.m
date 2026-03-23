function routeResult = run_route_case(routeSpec, snrDbList, frameworkCfg, precisionMode)
if nargin < 4 || isempty(precisionMode)
    precisionMode = "fine";
end

precisionMode = lower(string(precisionMode));
simLimits = select_limits(frameworkCfg, precisionMode, routeSpec);
progressLogPath = "";
if isfield(frameworkCfg, "progress") && isfield(frameworkCfg.progress, "logFilePath")
    progressLogPath = frameworkCfg.progress.logFilePath;
end

routeResult = struct();
routeResult.id = routeSpec.id;
routeResult.label = routeSpec.label;
routeResult.name = routeSpec.name;
routeResult.engine = routeSpec.engine;
routeResult.codec = routeSpec.codec;
routeResult.csiMode = routeSpec.csiMode;
routeResult.detector = routeSpec.detector;
routeResult.snrDb = snrDbList(:).';
routeResult.ber = zeros(size(snrDbList));
routeResult.bler = zeros(size(snrDbList));
routeResult.nmse = nan(size(snrDbList));
routeResult.runtimeSec = zeros(size(snrDbList));
routeResult.frames = zeros(size(snrDbList));
routeResult.debug = struct();
routeResult.meta = struct("precisionMode", char(precisionMode), "fallbackUsed", false);

log_progress(progressLogPath, sprintf( ...
    'Route %s started (%s, %d SNR points, precision=%s)', ...
    char(string(routeSpec.label)), char(string(routeSpec.engine)), numel(snrDbList), char(precisionMode)));

for i = 1:numel(snrDbList)
    routePercent = 100 * i / max(numel(snrDbList), 1);
    log_progress(progressLogPath, sprintf( ...
        'Route %s point %d/%d (%.1f%%): SNR = %.2f dB started', ...
        char(string(routeSpec.label)), i, numel(snrDbList), routePercent, snrDbList(i)));
    rng(routeSpec.seed + round(10 * snrDbList(i)));
    switch lower(routeSpec.engine)
        case "legacy"
            pointData = simulate_legacy_point(routeSpec, frameworkCfg, snrDbList(i), simLimits);
        case "main_snapshot"
            pointData = simulate_main_snapshot_point(routeSpec, frameworkCfg, snrDbList(i), simLimits);
        case "current"
            captureDebug = isfield(routeSpec, "captureDebug") && routeSpec.captureDebug ...
                && i == max(1, ceil(numel(snrDbList) / 2));
            pointData = simulate_current_branch_point(routeSpec, frameworkCfg, snrDbList(i), simLimits, captureDebug);
        otherwise
            error("run_route_case:UnknownEngine", "Unknown engine %s", routeSpec.engine);
    end

    routeResult.ber(i) = pointData.ber;
    routeResult.bler(i) = pointData.bler;
    routeResult.nmse(i) = pointData.nmse;
    routeResult.runtimeSec(i) = pointData.runtimeSec;
    routeResult.frames(i) = pointData.frames;
    if isfield(pointData, "debug") && ~isempty(fieldnames(pointData.debug))
        routeResult.debug = pointData.debug;
    end
    if isfield(pointData, "fallbackUsed") && pointData.fallbackUsed
        routeResult.meta.fallbackUsed = true;
    end
    log_progress(progressLogPath, sprintf( ...
        'Route %s point %d/%d finished: BER=%.3e, BLER=%.3e, NMSE=%.3e, frames=%d, runtime=%.2fs', ...
        char(string(routeSpec.label)), i, numel(snrDbList), routeResult.ber(i), routeResult.bler(i), ...
        routeResult.nmse(i), routeResult.frames(i), routeResult.runtimeSec(i)));
end

log_progress(progressLogPath, sprintf('Route %s finished', char(string(routeSpec.label))));
end

function simLimits = select_limits(frameworkCfg, precisionMode, routeSpec)
switch precisionMode
    case "coarse"
        simLimits = frameworkCfg.coarse;
    case "branch"
        simLimits = frameworkCfg.branchFine;
    case "sensitivity"
        simLimits = frameworkCfg.sensitivityFine;
    otherwise
        simLimits = frameworkCfg.fine;
end

if strcmpi(routeSpec.engine, "legacy")
    simLimits.frameInfoBits = frameworkCfg.legacy.frameInfoBits;
    if strcmpi(routeSpec.codec, "conv")
        if routeSpec.soft
            simLimits.frameInfoBits = frameworkCfg.legacy.softInfoBits;
        else
            simLimits.frameInfoBits = frameworkCfg.legacy.hardInfoBits;
        end
    end
end
end

function pointData = simulate_legacy_point(routeSpec, frameworkCfg, snrDb, simLimits)
pointTimer = tic;
bitErrTotal = 0;
bitTotal = 0;
blkErrTotal = 0;
frameCount = 0;

while frameCount < simLimits.maxFrames && ...
        (bitErrTotal < simLimits.minErrorBits || blkErrTotal < simLimits.minBlockErrors)

    frameCount = frameCount + 1;
    [bitErr, frameBits] = run_legacy_frame(routeSpec, frameworkCfg, snrDb, simLimits.frameInfoBits);
    bitErrTotal = bitErrTotal + bitErr;
    bitTotal = bitTotal + frameBits;
    blkErrTotal = blkErrTotal + double(bitErr > 0);
end

pointData = struct();
pointData.ber = bitErrTotal / max(bitTotal, 1);
pointData.bler = blkErrTotal / max(frameCount, 1);
pointData.nmse = NaN;
pointData.runtimeSec = toc(pointTimer);
pointData.frames = frameCount;
pointData.fallbackUsed = false;
end

function [bitErr, frameBits] = run_legacy_frame(routeSpec, frameworkCfg, snrDb, infoBitsLen)
trellis = frameworkCfg.common.trellis;
tblen = frameworkCfg.common.tblen;
nsoft = frameworkCfg.common.bpskLegacyNsoft;
Nfft = frameworkCfg.common.Nfft;
cpLen = frameworkCfg.common.cpLen;

txBits = randi([0 1], infoBitsLen, 1);
if strcmpi(routeSpec.codec, "conv")
    codedBits = convenc(txBits, trellis);
else
    codedBits = txBits;
end

sym = bpsk_mod(codedBits);
if mod(numel(sym), 2) ~= 0
    sym(end + 1) = 1;
end

padNum = mod(Nfft - mod(numel(sym), Nfft), Nfft);
if padNum > 0 && padNum < Nfft
    sym(end + 1:end + padNum, 1) = 1;
end

[s1Tx, s2Tx] = alamouti_encode(sym);
s1Tx = s1Tx / sqrt(2);
s2Tx = s2Tx / sqrt(2);

freq1 = reshape(s1Tx, Nfft, []);
freq2 = reshape(s2Tx, Nfft, []);
tx1 = ofdm_tx(freq1, Nfft, cpLen);
tx2 = ofdm_tx(freq2, Nfft, cpLen);

rx1 = add_complex_awgn(tx1 + tx2, snrDb);
rx2 = add_complex_awgn(tx1 + tx2, snrDb);

freqRx1 = ofdm_rx(rx1, Nfft, cpLen);
freqRx2 = ofdm_rx(rx2, Nfft, cpLen);
symHat = alamouti_decode_2rx_awgn(freqRx1(:), freqRx2(:));
symHat = symHat(1:numel(codedBits));

if strcmpi(routeSpec.codec, "conv")
    if routeSpec.soft
        softBits = soft_metric_quantize(real(symHat), nsoft);
        bitsHat = vitdec(softBits, trellis, tblen, "trunc", "soft", nsoft);
    else
        codedHat = bpsk_demod(symHat);
        bitsHat = vitdec(codedHat, trellis, tblen, "trunc", "hard");
    end
    bitsHat = bitsHat(1:numel(txBits));
else
    bitsHat = bpsk_demod(symHat);
    bitsHat = bitsHat(1:numel(txBits));
end

bitErr = sum(bitsHat ~= txBits);
frameBits = numel(txBits);
end

function pointData = simulate_main_snapshot_point(routeSpec, frameworkCfg, snrDb, simLimits)
cfg = main_snapshot_default_config(frameworkCfg);
cfg.maxFrames = simLimits.maxFrames;
cfg.minErrorBits = simLimits.minErrorBits;
cfg.minBlockErrors = simLimits.minBlockErrors;

bitErrTotal = 0;
bitTotal = 0;
blkErrTotal = 0;
nmseAccum = 0;
frameCount = 0;
pointTimer = tic;

while frameCount < cfg.maxFrames && ...
        (bitErrTotal < cfg.minErrorBits || blkErrTotal < cfg.minBlockErrors)

    frameCount = frameCount + 1;
    [txBits, txGrid1, txGrid2, meta] = main_snapshot_build_tx_frame(cfg, routeSpec);
    tx1 = ofdm_tx(txGrid1, cfg.Nfft, cfg.cpLen);
    tx2 = ofdm_tx(txGrid2, cfg.Nfft, cfg.cpLen);

    [rx1, rx2, Htrue, noiseVar] = main_snapshot_channel(tx1, tx2, cfg, snrDb);
    rxGrid1 = ofdm_rx(rx1, cfg.Nfft, cfg.cpLen);
    rxGrid2 = ofdm_rx(rx2, cfg.Nfft, cfg.cpLen);

    if strcmpi(routeSpec.csiMode, "ideal")
        Hhat = Htrue;
        frameNmse = 0;
    else
        Hhat = main_snapshot_estimate_ls(rxGrid1, rxGrid2, txGrid1, txGrid2, cfg.pilotIdx);
        frameNmse = main_snapshot_nmse(Hhat, Htrue);
    end

    rxData11 = rxGrid1(cfg.dataIdx, 3);
    rxData12 = rxGrid1(cfg.dataIdx, 4);
    rxData21 = rxGrid2(cfg.dataIdx, 3);
    rxData22 = rxGrid2(cfg.dataIdx, 4);
    Hdata = Hhat(:, :, cfg.dataIdx);

    [symHat, effGain] = main_snapshot_alamouti_decode(rxData11, rxData12, rxData21, rxData22, ...
        Hdata, noiseVar, routeSpec.detector);

    if strcmpi(routeSpec.codec, "conv")
        if routeSpec.soft
            llr = main_snapshot_llr(symHat, effGain, noiseVar);
            codedBitsHat = quantize_llr_for_viterbi(llr, frameworkCfg.common.viterbiNsoft);
        else
            codedBitsHat = bpsk_demod(symHat);
        end

        if routeSpec.interleaved
            codedBitsHat = deinterleave_bits(codedBitsHat, meta.interleaverPattern);
        end

        if routeSpec.soft
            bitsHat = vitdec(codedBitsHat, cfg.trellis, cfg.tblen, "trunc", "soft", frameworkCfg.common.viterbiNsoft);
        else
            bitsHat = vitdec(codedBitsHat, cfg.trellis, cfg.tblen, "trunc", "hard");
        end
        bitsHat = bitsHat(1:numel(txBits));
    else
        bitsHat = bpsk_demod(symHat);
        bitsHat = bitsHat(1:numel(txBits));
    end

    bitErrFrame = sum(bitsHat ~= txBits);
    bitErrTotal = bitErrTotal + bitErrFrame;
    bitTotal = bitTotal + numel(txBits);
    blkErrTotal = blkErrTotal + double(bitErrFrame > 0);
    nmseAccum = nmseAccum + frameNmse;
end

pointData = struct();
pointData.ber = bitErrTotal / max(bitTotal, 1);
pointData.bler = blkErrTotal / max(frameCount, 1);
pointData.nmse = nmseAccum / max(frameCount, 1);
pointData.runtimeSec = toc(pointTimer);
pointData.frames = frameCount;
pointData.fallbackUsed = false;
end

function cfg = main_snapshot_default_config(frameworkCfg)
cfg = struct();
cfg.Nfft = frameworkCfg.common.Nfft;
cfg.cpLen = frameworkCfg.common.cpLen;
cfg.channelLen = 4;
cfg.pilotSpacing = 4;
cfg.pilotValue = 1;
cfg.pilotIdx = 1:cfg.pilotSpacing:cfg.Nfft;
cfg.dataIdx = setdiff(1:cfg.Nfft, cfg.pilotIdx);
cfg.maxFrames = 10;
cfg.minErrorBits = 60;
cfg.minBlockErrors = 4;
cfg.nsoft = frameworkCfg.common.viterbiNsoft;
cfg.trellis = frameworkCfg.common.trellis;
cfg.tblen = frameworkCfg.common.tblen;
cfg.infoBitsPerFrameUncoded = 2 * numel(cfg.dataIdx);
cfg.infoBitsPerFrameCoded = numel(cfg.dataIdx);
end

function [txBits, txGrid1, txGrid2, meta] = main_snapshot_build_tx_frame(cfg, routeSpec)
if strcmpi(routeSpec.codec, "conv")
    txBits = randi([0 1], cfg.infoBitsPerFrameCoded, 1);
    codedBits = convenc(txBits, cfg.trellis);
    if routeSpec.interleaved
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

targetSymCount = 2 * numel(cfg.dataIdx);
if numel(modSymbols) < targetSymCount
    modSymbols(end + 1:targetSymCount, 1) = 1;
elseif numel(modSymbols) > targetSymCount
    modSymbols = modSymbols(1:targetSymCount);
end

s1 = modSymbols(1:2:end) / sqrt(2);
s2 = modSymbols(2:2:end) / sqrt(2);

txGrid1 = zeros(cfg.Nfft, 4);
txGrid2 = zeros(cfg.Nfft, 4);
[pilotTx1, pilotTx2] = main_snapshot_insert_pilots(cfg);
txGrid1(:, 1:2) = pilotTx1(:, 1:2);
txGrid2(:, 1:2) = pilotTx2(:, 1:2);
txGrid1(cfg.dataIdx, 3) = s1;
txGrid2(cfg.dataIdx, 3) = s2;
txGrid1(cfg.dataIdx, 4) = -conj(s2);
txGrid2(cfg.dataIdx, 4) = conj(s1);

meta = struct();
meta.interleaverPattern = pattern;
end

function [pilotTx1, pilotTx2] = main_snapshot_insert_pilots(cfg)
pilotTx1 = zeros(cfg.Nfft, 2);
pilotTx2 = zeros(cfg.Nfft, 2);
pilotTx1(cfg.pilotIdx, 1) = cfg.pilotValue;
pilotTx2(cfg.pilotIdx, 2) = cfg.pilotValue;
end

function [rx1, rx2, Hfreq, noiseVar] = main_snapshot_channel(tx1, tx2, cfg, snrDb)
L = cfg.channelLen;
h11 = (randn(L, 1) + 1i * randn(L, 1)) / sqrt(2 * L);
h12 = (randn(L, 1) + 1i * randn(L, 1)) / sqrt(2 * L);
h21 = (randn(L, 1) + 1i * randn(L, 1)) / sqrt(2 * L);
h22 = (randn(L, 1) + 1i * randn(L, 1)) / sqrt(2 * L);

sig1 = filter(h11, 1, tx1) + filter(h12, 1, tx2);
sig2 = filter(h21, 1, tx1) + filter(h22, 1, tx2);
signalPower = mean(abs([sig1; sig2]).^2);
noiseVar = signalPower / (10^(snrDb / 10));
rx1 = sig1 + sqrt(noiseVar / 2) * (randn(size(sig1)) + 1i * randn(size(sig1)));
rx2 = sig2 + sqrt(noiseVar / 2) * (randn(size(sig2)) + 1i * randn(size(sig2)));

Hfreq = zeros(2, 2, cfg.Nfft);
Hfreq(1, 1, :) = fft(h11, cfg.Nfft);
Hfreq(1, 2, :) = fft(h12, cfg.Nfft);
Hfreq(2, 1, :) = fft(h21, cfg.Nfft);
Hfreq(2, 2, :) = fft(h22, cfg.Nfft);
end

function Hhat = main_snapshot_estimate_ls(rxGrid1, rxGrid2, txGrid1, txGrid2, pilotIdx)
pilotTx1 = txGrid1(pilotIdx, 1);
pilotTx2 = txGrid2(pilotIdx, 2);
y11 = rxGrid1(pilotIdx, 1);
y21 = rxGrid2(pilotIdx, 1);
y12 = rxGrid1(pilotIdx, 2);
y22 = rxGrid2(pilotIdx, 2);

Hpilot = zeros(2, 2, numel(pilotIdx));
Hpilot(1, 1, :) = y11 ./ pilotTx1;
Hpilot(2, 1, :) = y21 ./ pilotTx1;
Hpilot(1, 2, :) = y12 ./ pilotTx2;
Hpilot(2, 2, :) = y22 ./ pilotTx2;

Nfft = size(rxGrid1, 1);
Hhat = zeros(2, 2, Nfft);
toneAxis = 1:Nfft;
for rx = 1:2
    for tx = 1:2
        pilotValues = squeeze(Hpilot(rx, tx, :)).';
        Hhat(rx, tx, :) = interp1(pilotIdx, pilotValues, toneAxis, "linear", "extrap");
    end
end
end

function [symHat, effGain] = main_snapshot_alamouti_decode(y11, y12, y21, y22, H, noiseVar, detector)
y11 = y11(:);
y12 = y12(:);
y21 = y21(:);
y22 = y22(:);
numTone = numel(y11);

symHat = zeros(2 * numTone, 1);
effGain = zeros(2 * numTone, 1);
for k = 1:numTone
    h11 = H(1, 1, k);
    h12 = H(1, 2, k);
    h21 = H(2, 1, k);
    h22 = H(2, 2, k);

    z1 = conj(h11) * y11(k) + h12 * conj(y12(k)) + conj(h21) * y21(k) + h22 * conj(y22(k));
    z2 = conj(h12) * y11(k) - h11 * conj(y12(k)) + conj(h22) * y21(k) - h21 * conj(y22(k));

    gain = abs(h11)^2 + abs(h12)^2 + abs(h21)^2 + abs(h22)^2;
    if strcmpi(detector, "mmse")
        denom = gain + noiseVar;
    else
        denom = gain + eps;
    end

    symHat(2 * k - 1) = z1 / denom;
    symHat(2 * k) = z2 / denom;
    effGain(2 * k - 1:2 * k) = gain;
end
end

function llr = main_snapshot_llr(symHat, effGain, noiseVar)
effVar = noiseVar ./ max(effGain, eps);
llr = 2 * real(symHat) ./ max(effVar, eps);
llr = llr(:);
end

function nmse = main_snapshot_nmse(Hhat, Htrue)
errPower = sum(abs(Hhat(:) - Htrue(:)).^2);
refPower = sum(abs(Htrue(:)).^2);
nmse = errPower / max(refPower, eps);
end

function pointData = simulate_current_branch_point(routeSpec, frameworkCfg, snrDb, simLimits, captureDebug)
cfgOverrides = struct();
if isfield(routeSpec, "simConfigOverrides") && ~isempty(routeSpec.simConfigOverrides)
    cfgOverrides = routeSpec.simConfigOverrides;
end
cfg = default_sim_config(cfgOverrides);
cfg.seed = routeSpec.seed;
cfg.maxFrames = simLimits.maxFrames;
cfg.minErrorBits = simLimits.minErrorBits;
cfg.minBlockErrors = simLimits.minBlockErrors;
cfg.csiMode = lower(routeSpec.csiMode);
cfg.detectorMode = lower(routeSpec.detector);
cfg.detector = lower(routeSpec.detector);
if strcmpi(routeSpec.codec, "conv")
    cfg.llr.mode = "approx";
    cfg.llrMode = "approx";
else
    cfg.llr.mode = "maxlog";
    cfg.llrMode = "maxlog";
end
cfg.debug.captureFrame = captureDebug;

simMode = struct();
simMode.name = routeSpec.id;
simMode.codec = lower(routeSpec.codec);
simMode.coded = ~strcmpi(routeSpec.codec, "none");
simMode.interleaved = routeSpec.interleaved;
simMode.soft = routeSpec.soft;
simMode.csiMode = lower(routeSpec.csiMode);
simMode.detector = lower(routeSpec.detector);
if strcmpi(routeSpec.codec, "conv")
    simMode.llrMode = "approx";
else
    simMode.llrMode = "maxlog";
end

result = sim_mimo_stbc_ofdm(cfg, snrDb, simMode);
pointData = result;
pointData.fallbackUsed = strcmpi(routeSpec.codec, "nrldpc") && ~cfg.ldpc.use5GToolbox;
if ~isfield(pointData, "debug")
    pointData.debug = struct();
end
end

function rx = add_complex_awgn(tx, snrDb)
sigPow = mean(abs(tx(:)).^2);
noiseVar = sigPow / (10^(snrDb / 10));
rx = tx + sqrt(noiseVar / 2) * (randn(size(tx)) + 1i * randn(size(tx)));
end
