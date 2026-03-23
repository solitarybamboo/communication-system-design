
function rxInfoBits = decode_bits(bitMetric, cfg, meta)
infoLen = meta.infoLen;

switch lower(cfg.coding.type)
    case 'none'
        if strcmpi(cfg.rx.decoderInput, 'soft')
            rxInfoBits = bitMetric < 0;
        else
            rxInfoBits = logical(bitMetric(:));
        end
        rxInfoBits = rxInfoBits(1:infoLen);

    case 'conv'
        switch lower(cfg.rx.decoderInput)
            case 'hard'
                hardBits = logical(bitMetric(:));
                dec = vitdec(hardBits, cfg.coding.convTrellis, cfg.coding.tblen, 'trunc', 'hard');
            case 'soft'
                % MATLAB 的 unquant Viterbi 通常希望“越大越像 0，越小越像 1”
                % 这里 BPSK: 0->+1, 1->-1，因此给 vitdec 输入 -LLR 更稳。
                dec = vitdec(-bitMetric(:), cfg.coding.convTrellis, cfg.coding.tblen, 'trunc', 'unquant');
            otherwise
                error('未知卷积码译码模式');
        end
        rxInfoBits = logical(dec(1:infoLen));

    case 'nrldpc'
        rxInfoBits = nrldpc_decode_wrapper(bitMetric(:), meta, cfg);
        rxInfoBits = rxInfoBits(1:infoLen);

    otherwise
        error('未知编码类型');
end
end
