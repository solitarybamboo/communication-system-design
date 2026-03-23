
function bitMetric = demap_bpsk(eqSym, llr, cfg)
switch lower(cfg.rx.decoderInput)
    case 'hard'
        bitMetric = real(eqSym) < 0;
    case 'soft'
        bitMetric = llr(:);
    otherwise
        error('未知译码输入类型');
end
end
