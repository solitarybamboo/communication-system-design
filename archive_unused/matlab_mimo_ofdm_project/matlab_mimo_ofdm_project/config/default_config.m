
function cfg = default_config()
cfg.expName = 'BaseExp';

cfg.general.rngSeed = 20260323;
cfg.general.numFrames = 80;
cfg.general.snrDbList = -4:2:12;

cfg.ofdm.Nfft = 64;
cfg.ofdm.numSym = 12;        % 必须为偶数，便于 Alamouti 跨两个 OFDM symbol
cfg.ofdm.cpLen = 16;

cfg.tx.nTx = 2;
cfg.rx.nRx = 2;

cfg.mod.type = 'BPSK';

cfg.pilot.enable = true;
cfg.pilot.spacing = 4;
cfg.pilot.offsetTx1 = 1;
cfg.pilot.offsetTx2 = 3;
cfg.pilot.value = 1 + 0j;

cfg.channel.model = 'freqSelectiveMIMO';   % awgn / flatRayleigh / freqSelectiveMIMO
cfg.channel.numTaps = 4;
cfg.channel.pdpDb = [0 -3 -6 -9];
cfg.channel.dopplerHz = 15;
cfg.channel.symDuration = 1e-3;

cfg.coding.type = 'none';                 % none / conv / nrldpc
cfg.coding.rate = 1/2;
cfg.coding.convTrellis = poly2trellis(7, [171 133]);
cfg.coding.tblen = 35;
cfg.coding.ldpcMaxIter = 20;

cfg.interleaver.enable = false;
cfg.interleaver.seed = 2026;

cfg.rx.csiType = 'Ideal';                 % Ideal / LS / LMMSE2D
cfg.rx.detector = 'ZF';                   % ZF / MMSE
cfg.rx.decoderInput = 'hard';             % hard / soft

cfg.metrics.saveExampleCSI = true;
end
