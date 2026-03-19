function cfg = default_sim_config()

cfg.Nfft = 64;
cfg.cpLen = 16;
cfg.channelLen = 4;
cfg.pilotSpacing = 4;
cfg.maxFrames = 300;
cfg.minErrorBits = 200;
cfg.nsoft = 5;

cfg.trellis = poly2trellis(7, [133 171]);
cfg.tblen = 35;

cfg.pilotValue = 1;
cfg.pilotIdx = 1:cfg.pilotSpacing:cfg.Nfft;
cfg.dataIdx = setdiff(1:cfg.Nfft, cfg.pilotIdx);

% Each STBC block consumes two subcarriers' worth of symbols.
cfg.infoBitsPerFrameUncoded = 2 * numel(cfg.dataIdx);
cfg.infoBitsPerFrameCoded = numel(cfg.dataIdx);

end
