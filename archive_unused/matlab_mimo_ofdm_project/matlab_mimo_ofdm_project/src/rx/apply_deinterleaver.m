
function bitsOut = apply_deinterleaver(bitsIn, state, cfg)
if ~cfg.interleaver.enable || isempty(state) || isempty(state.iperm)
    bitsOut = bitsIn;
    return;
end
bitsOut = bitsIn(state.iperm);
end
