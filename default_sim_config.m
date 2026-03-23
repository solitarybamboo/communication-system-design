function cfg = default_sim_config(overrides)

cfg.seed = 2026;

% OFDM numerology
cfg.Nfft = 64;
cfg.cpLen = 16;
cfg.numOFDMSymbols = 14;          % One frame uses 7 Alamouti pairs
cfg.subcarrierSpacing = 15e3;     % Hz
cfg.sampleRate = cfg.Nfft * cfg.subcarrierSpacing;
cfg.numTx = 2;
cfg.numRx = 2;

% Monte-Carlo stopping criteria
cfg.maxFrames = 40;
cfg.minErrorBits = 200;
cfg.minBlockErrors = 10;

% Legacy convolutional baseline
cfg.nsoft = 5;
cfg.trellis = poly2trellis(7, [133 171]);
cfg.tblen = 35;

% Pilot configuration: comb pilots on every OFDM symbol
cfg.pilot.spacing = 4;
cfg.pilot.value = 1;
cfg.pilot.pattern = 'comb';
cfg.pilot.txOrthMode = 'time-orthogonal';
cfg.pilot.symbolsEvery = 1;
cfg.pilotIdx = 1:cfg.pilot.spacing:cfg.Nfft;
cfg.dataIdx = setdiff(1:cfg.Nfft, cfg.pilotIdx);

% Frame sizing
cfg.numStbcPairs = cfg.numOFDMSymbols / 2;
cfg.numPilotSubcarriers = numel(cfg.pilotIdx);
cfg.numDataSubcarriers = numel(cfg.dataIdx);
cfg.codedBitsPerFrame = 2 * cfg.numDataSubcarriers * cfg.numStbcPairs;
cfg.infoBitsPerFrameUncoded = cfg.codedBitsPerFrame;
cfg.infoBitsPerFrameCoded = floor(cfg.codedBitsPerFrame / 2);

% Default receiver controls (cases can override these)
cfg.csiMode = 'lmmse2d';
cfg.detector = 'mmse';
cfg.llrMode = 'maxlog';

% 5G NR QC-LDPC configuration
cfg.ldpc.enable = true;
cfg.ldpc.targetCodeRate = 0.5;
cfg.ldpc.rv = 0;
cfg.ldpc.maxIterations = 12;
cfg.ldpc.algorithm = 'Layered belief propagation';
cfg.ldpc.use5GToolbox = exist('nrLDPCEncode', 'file') == 2 && ...
    exist('nrLDPCDecode', 'file') == 2 && ...
    exist('nrRateMatchLDPC', 'file') == 2;
cfg.ldpc.transportBlockSize = choose_ldpc_tbs(cfg.codedBitsPerFrame, cfg.ldpc.targetCodeRate);
cfg.ldpc.todoFallback = 'TODO: replace fallback convolutional proxy with a standards-compliant LDPC implementation if 5G Toolbox is unavailable.';

if cfg.ldpc.use5GToolbox
    cfg.ldpc.info = nrDLSCHInfo(cfg.ldpc.transportBlockSize, cfg.ldpc.targetCodeRate);
    cfg.ldpc.crcPolynomial = cfg.ldpc.info.CRC;
else
    cfg.ldpc.info = struct();
    cfg.ldpc.crcPolynomial = '24A';
end

% Channel configuration
cfg.channel.profile = 'TDL-C';
cfg.channel.model = 'tdl';
cfg.channel.delaySpread = 300e-9;
cfg.channel.fc = 3.5e9;
cfg.channel.speedKmh = 30;
cfg.channel.maxDoppler = kmh_to_doppler(cfg.channel.speedKmh, cfg.channel.fc);
cfg.channel.use5GToolbox = exist('nrTDLChannel', 'file') == 2;
cfg.channel.randomStream = 'mt19937ar with seed';
cfg.channel.seed = 73;
cfg.channel.normalizePathGains = true;
cfg.channel.normalizeChannelOutputs = true;
cfg.channel.timingMode = 'perfect';
cfg.channel.awgnMatrix = eye(cfg.numRx, cfg.numTx);
cfg.channel.todoFallback = 'TODO: upgrade fallback channel to a full TDL-C tap model when 5G Toolbox is unavailable.';

[cfg.channel.pathDelays, cfg.channel.averagePathGains] = get_channel_profile(cfg);

% Channel estimation configuration
cfg.estimation.csiMode = cfg.csiMode;
cfg.estimation.method = 'lmmse2d';
cfg.estimation.freqInterp = 'linear';
cfg.estimation.timeInterp = 'linear';
cfg.estimation.diagLoading = 1e-3;
cfg.estimation.pilotNoiseInflation = 1.0;
cfg.estimation.timeCorrelation = 'jakes';
cfg.estimation.freqCorrelation = 'pdp';

% Detector and LLR configuration
cfg.detectorMode = cfg.detector;
cfg.llr.mode = cfg.llrMode;
cfg.llr.eps = 1e-9;

% Experiment debug hooks
cfg.debug.captureFrame = false;
cfg.debug.captureOnlyFirst = true;
cfg.debug.legacyIdealShift = [0 0 1 1];

if nargin >= 1 && ~isempty(overrides)
    cfg = apply_struct_overrides(cfg, overrides);
end
cfg = refresh_derived_fields(cfg);

end

function tbs = choose_ldpc_tbs(codedBitsPerFrame, targetRate)
nominal = max(24, floor(codedBitsPerFrame * targetRate) - 24);
tbs = 8 * floor(nominal / 8);
if tbs < 24
    tbs = 24;
end
end

function fd = kmh_to_doppler(speedKmh, fc)
c = physconst('lightspeed');
fd = (speedKmh / 3.6) / c * fc;
end

function [pathDelays, averagePathGains] = get_channel_profile(cfg)
if cfg.channel.use5GToolbox
    ch = nrTDLChannel;
    ch.DelayProfile = cfg.channel.profile;
    ch.DelaySpread = cfg.channel.delaySpread;
    ch.MaximumDopplerShift = cfg.channel.maxDoppler;
    ch.SampleRate = cfg.sampleRate;
    ch.NumTransmitAntennas = cfg.numTx;
    ch.NumReceiveAntennas = cfg.numRx;
    ch.NormalizePathGains = cfg.channel.normalizePathGains;
    ch.NormalizeChannelOutputs = cfg.channel.normalizeChannelOutputs;
    infoStruct = info(ch);
    pathDelays = infoStruct.PathDelays(:);
    averagePathGains = infoStruct.AveragePathGains(:);
else
    pathDelays = (0:cfg.numTx + cfg.numRx - 1).' * (cfg.channel.delaySpread / 4);
    averagePathGains = [0; -3; -6; -9];
end
end

function cfg = refresh_derived_fields(cfg)
cfg.pilotIdx = 1:cfg.pilot.spacing:cfg.Nfft;
cfg.dataIdx = setdiff(1:cfg.Nfft, cfg.pilotIdx);
cfg.numPilotSubcarriers = numel(cfg.pilotIdx);
cfg.numDataSubcarriers = numel(cfg.dataIdx);
cfg.numStbcPairs = cfg.numOFDMSymbols / 2;
cfg.codedBitsPerFrame = 2 * cfg.numDataSubcarriers * cfg.numStbcPairs;
cfg.infoBitsPerFrameUncoded = cfg.codedBitsPerFrame;
cfg.infoBitsPerFrameCoded = floor(cfg.codedBitsPerFrame / 2);

cfg.csiMode = char(string(cfg.csiMode));
cfg.detector = char(string(cfg.detector));
cfg.llrMode = char(string(cfg.llrMode));
cfg.estimation.csiMode = cfg.csiMode;
cfg.estimation.method = cfg.csiMode;
cfg.detectorMode = cfg.detector;
cfg.llr.mode = cfg.llrMode;

cfg.channel.maxDoppler = kmh_to_doppler(cfg.channel.speedKmh, cfg.channel.fc);
cfg.ldpc.transportBlockSize = choose_ldpc_tbs(cfg.codedBitsPerFrame, cfg.ldpc.targetCodeRate);

if cfg.ldpc.use5GToolbox
    cfg.ldpc.info = nrDLSCHInfo(cfg.ldpc.transportBlockSize, cfg.ldpc.targetCodeRate);
    cfg.ldpc.crcPolynomial = cfg.ldpc.info.CRC;
else
    cfg.ldpc.info = struct();
    cfg.ldpc.crcPolynomial = '24A';
end

[cfg.channel.pathDelays, cfg.channel.averagePathGains] = get_channel_profile(cfg);
end

function base = apply_struct_overrides(base, overrides)
fields = fieldnames(overrides);
for idx = 1:numel(fields)
    key = fields{idx};
    value = overrides.(key);
    if isstruct(value) && isfield(base, key) && isstruct(base.(key))
        base.(key) = apply_struct_overrides(base.(key), value);
    else
        base.(key) = value;
    end
end
end
