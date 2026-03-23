
function [bitsOut, state] = apply_interleaver(bitsIn, cfg)
state = struct('perm', [], 'iperm', []);
if ~cfg.interleaver.enable
    bitsOut = bitsIn;
    return;
end

rng(cfg.interleaver.seed);
perm = randperm(numel(bitsIn));
iperm = zeros(size(perm));
iperm(perm) = 1:numel(perm);

bitsOut = bitsIn(perm);
state.perm = perm;
state.iperm = iperm;
end
