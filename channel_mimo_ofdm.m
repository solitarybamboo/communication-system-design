function [rx1, rx2, Hgrid, noiseVarFreq, chanMeta] = channel_mimo_ofdm(tx1, tx2, cfg, snr_dB)

txWaveform = [tx1(:), tx2(:)];
numSamples = size(txWaveform, 1);

switch lower(resolve_channel_model(cfg))
    case 'awgn'
        [rxWaveform, Hgrid, noiseVarFreq, chanMeta] = run_awgn_channel(txWaveform, cfg, snr_dB);
    case 'flat-rayleigh'
        [rxWaveform, Hgrid, noiseVarFreq, chanMeta] = run_flat_rayleigh_channel(txWaveform, cfg, snr_dB);
    otherwise
        if cfg.channel.use5GToolbox
            [rxWaveform, Hgrid, noiseVarFreq, chanMeta] = run_tdl_channel(txWaveform, cfg, snr_dB);
        else
            [rxWaveform, Hgrid, noiseVarFreq, chanMeta] = run_fallback_channel(txWaveform, cfg, snr_dB);
        end
end

rx1 = rxWaveform(:, 1);
rx2 = rxWaveform(:, 2);

% Guarantee waveform length remains consistent with the OFDM receiver.
if size(rxWaveform, 1) ~= numSamples
    rx1 = rx1(1:numSamples);
    rx2 = rx2(1:numSamples);
end

end

function model = resolve_channel_model(cfg)
if isfield(cfg, 'channel') && isfield(cfg.channel, 'model') && ~isempty(cfg.channel.model)
    model = char(string(cfg.channel.model));
else
    model = 'tdl';
end
end

function [rxWaveform, Hgrid, noiseVarFreq, chanMeta] = run_awgn_channel(txWaveform, cfg, snr_dB)
Hstatic = cfg.channel.awgnMatrix;
rxNoiseless = txWaveform * Hstatic.';
noiseVarTime = mean(abs(rxNoiseless(:)).^2) / (10^(snr_dB / 10));
noise = sqrt(noiseVarTime / 2) * ...
    (randn(size(rxNoiseless)) + 1i * randn(size(rxNoiseless)));

rxWaveform = rxNoiseless + noise;
noiseVarFreq = cfg.Nfft * noiseVarTime;
Hgrid = repmat(Hstatic, 1, 1, cfg.Nfft, cfg.numOFDMSymbols);
chanMeta = struct( ...
    'pathDelays', 0, ...
    'averagePathGains', 0, ...
    'timingOffset', 0, ...
    'sampleIndices', ofdm_symbol_sample_indices(1, cfg, size(txWaveform, 1)), ...
    'model', 'awgn');
end

function [rxWaveform, Hgrid, noiseVarFreq, chanMeta] = run_flat_rayleigh_channel(txWaveform, cfg, snr_dB)
Hstatic = (randn(cfg.numRx, cfg.numTx) + 1i * randn(cfg.numRx, cfg.numTx)) / sqrt(2 * cfg.numTx);
rxNoiseless = txWaveform * Hstatic.';
noiseVarTime = mean(abs(rxNoiseless(:)).^2) / (10^(snr_dB / 10));
noise = sqrt(noiseVarTime / 2) * ...
    (randn(size(rxNoiseless)) + 1i * randn(size(rxNoiseless)));

rxWaveform = rxNoiseless + noise;
noiseVarFreq = cfg.Nfft * noiseVarTime;
Hgrid = repmat(Hstatic, 1, 1, cfg.Nfft, cfg.numOFDMSymbols);
chanMeta = struct( ...
    'pathDelays', 0, ...
    'averagePathGains', 0, ...
    'timingOffset', 0, ...
    'sampleIndices', ofdm_symbol_sample_indices(1, cfg, size(txWaveform, 1)), ...
    'model', 'flat-rayleigh');
end

function [rxWaveform, Hgrid, noiseVarFreq, chanMeta] = run_tdl_channel(txWaveform, cfg, snr_dB)
chan = nrTDLChannel;
chan.DelayProfile = cfg.channel.profile;
chan.DelaySpread = cfg.channel.delaySpread;
chan.MaximumDopplerShift = cfg.channel.maxDoppler;
chan.SampleRate = cfg.sampleRate;
chan.NumTransmitAntennas = cfg.numTx;
chan.NumReceiveAntennas = cfg.numRx;
chan.RandomStream = cfg.channel.randomStream;
chan.Seed = cfg.channel.seed + randi([0 10^5]);
chan.NormalizePathGains = cfg.channel.normalizePathGains;
chan.NormalizeChannelOutputs = cfg.channel.normalizeChannelOutputs;

chanInfo = info(chan);
pathFilters = getPathFilters(chan);

padLen = chanInfo.MaximumChannelDelay + cfg.Nfft + cfg.cpLen;
txPadded = [txWaveform; zeros(padLen, cfg.numTx)];
[rxPadded, pathGains] = chan(txPadded);

if exist('nrPerfectTimingEstimate', 'file') == 2
    timingOffset = nrPerfectTimingEstimate(pathGains, pathFilters);
else
    timingOffset = chanInfo.ChannelFilterDelay;
end

startIdx = timingOffset + 1;
stopIdx = startIdx + size(txWaveform, 1) - 1;
rxNoiseless = rxPadded(startIdx:stopIdx, :);

noiseVarTime = mean(abs(rxNoiseless(:)).^2) / (10^(snr_dB / 10));
noise = sqrt(noiseVarTime / 2) * ...
    (randn(size(rxNoiseless)) + 1i * randn(size(rxNoiseless)));
rxWaveform = rxNoiseless + noise;

noiseVarFreq = cfg.Nfft * noiseVarTime;
sampleIdx = ofdm_symbol_sample_indices(startIdx, cfg, size(pathGains, 1));
txGrid1 = ofdm_rx(txWaveform(:, 1), cfg.Nfft, cfg.cpLen);
txGrid2 = ofdm_rx(txWaveform(:, 2), cfg.Nfft, cfg.cpLen);
rxGrid1Noiseless = ofdm_rx(rxNoiseless(:, 1), cfg.Nfft, cfg.cpLen);
rxGrid2Noiseless = ofdm_rx(rxNoiseless(:, 2), cfg.Nfft, cfg.cpLen);
Hgrid = estimate_effective_channel_grid(txGrid1, txGrid2, rxGrid1Noiseless, rxGrid2Noiseless, cfg);

chanMeta = struct();
chanMeta.pathGains = pathGains;
chanMeta.pathFilters = pathFilters;
chanMeta.pathDelays = chanInfo.PathDelays(:);
chanMeta.averagePathGains = chanInfo.AveragePathGains(:);
chanMeta.timingOffset = timingOffset;
chanMeta.sampleIndices = sampleIdx;
end

function [rxWaveform, Hgrid, noiseVarFreq, chanMeta] = run_fallback_channel(txWaveform, cfg, snr_dB)
warn_channel_fallback_once(cfg);

L = max(4, numel(cfg.channel.pathDelays));
h = (randn(L, cfg.numRx, cfg.numTx) + 1i * randn(L, cfg.numRx, cfg.numTx)) / sqrt(2 * L);

sig = zeros(size(txWaveform, 1), cfg.numRx);
for rx = 1:cfg.numRx
    for tx = 1:cfg.numTx
        sig(:, rx) = sig(:, rx) + filter(squeeze(h(:, rx, tx)), 1, txWaveform(:, tx));
    end
end

noiseVarTime = mean(abs(sig(:)).^2) / (10^(snr_dB / 10));
noise = sqrt(noiseVarTime / 2) * (randn(size(sig)) + 1i * randn(size(sig)));
rxWaveform = sig + noise;
noiseVarFreq = cfg.Nfft * noiseVarTime;

Hgrid = zeros(cfg.numRx, cfg.numTx, cfg.Nfft, cfg.numOFDMSymbols);
for rx = 1:cfg.numRx
    for tx = 1:cfg.numTx
        Hfreq = fft(squeeze(h(:, rx, tx)), cfg.Nfft);
        Hgrid(rx, tx, :, :) = repmat(Hfreq(:), 1, cfg.numOFDMSymbols);
    end
end

chanMeta = struct('pathDelays', cfg.channel.pathDelays, ...
    'averagePathGains', cfg.channel.averagePathGains, ...
    'timingOffset', 0, ...
    'sampleIndices', ofdm_symbol_sample_indices(1, cfg, size(txWaveform, 1)), ...
    'model', 'tdl-fallback');
end

function warn_channel_fallback_once(cfg)
persistent warned;
if isempty(warned) || ~warned
    warning('channel_mimo_ofdm:Fallback', ...
        ['nrTDLChannel unavailable. Falling back to a static tapped MIMO channel. ' ...
         '%s'], cfg.channel.todoFallback);
    warned = true;
end
end

function sampleIdx = ofdm_symbol_sample_indices(startIdx, cfg, numSnapshots)
symLen = cfg.Nfft + cfg.cpLen;
sampleIdx = zeros(cfg.numOFDMSymbols, 1);
for symIdx = 1:cfg.numOFDMSymbols
    centerSample = startIdx + (symIdx - 1) * symLen + cfg.cpLen + floor(cfg.Nfft / 2);
    sampleIdx(symIdx) = min(max(centerSample, 1), numSnapshots);
end
end

function Hgrid = estimate_effective_channel_grid(txGrid1, txGrid2, rxGrid1, rxGrid2, cfg)
Hgrid = zeros(cfg.numRx, cfg.numTx, cfg.Nfft, cfg.numOFDMSymbols);
rxGrids = cat(3, rxGrid1, rxGrid2);

for pairIdx = 1:cfg.numStbcPairs
    sym1 = 2 * pairIdx - 1;
    sym2 = 2 * pairIdx;
    for k = 1:cfg.Nfft
        X = [
            txGrid1(k, sym1), txGrid2(k, sym1)
            txGrid1(k, sym2), txGrid2(k, sym2)
        ];

        if rank(X) < cfg.numTx
            continue;
        end

        for rx = 1:cfg.numRx
            y = [rxGrids(k, sym1, rx); rxGrids(k, sym2, rx)];
            hPair = X \ y;
            Hgrid(rx, :, k, sym1) = hPair.';
            Hgrid(rx, :, k, sym2) = hPair.';
        end
    end
end
end
