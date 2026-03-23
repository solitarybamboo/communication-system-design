
function [infoBits, codedBits, meta] = encode_bits(cfg, codedBitCapacity)
meta = struct();

switch lower(cfg.coding.type)
    case 'none'
        infoLen = codedBitCapacity;
        infoBits = randi([0 1], infoLen, 1);
        codedBits = infoBits;
        meta.infoLen = infoLen;
        meta.codedLen = numel(codedBits);

    case 'conv'
        infoLen = floor(codedBitCapacity * cfg.coding.rate);
        infoBits = randi([0 1], infoLen, 1);
        codedBits = convenc(infoBits, cfg.coding.convTrellis);
        codedBits = fit_len_bits(codedBits, codedBitCapacity);
        meta.infoLen = infoLen;
        meta.codedLen = numel(codedBits);

    case 'nrldpc'
        infoLen = floor(codedBitCapacity * cfg.coding.rate);
        infoBits = randi([0 1], infoLen, 1);
        [codedBits, metaLdpc] = nrldpc_encode_wrapper(infoBits, codedBitCapacity);
        meta = metaLdpc;
        meta.infoLen = infoLen;
        meta.codedLen = numel(codedBits);

    otherwise
        error('未知编码类型');
end
end
