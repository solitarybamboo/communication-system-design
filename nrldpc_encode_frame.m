function [codedBits, meta] = nrldpc_encode_frame(txBits, cfg)

txBits = int8(txBits(:));
meta.transportBlockSize = numel(txBits);
meta.rateMatchedLength = cfg.codedBitsPerFrame;
meta.fallbackUsed = false;

if cfg.ldpc.use5GToolbox
    info = cfg.ldpc.info;
    tbCrc = nrCRCEncode(txBits, cfg.ldpc.crcPolynomial);
    cbs = nrCodeBlockSegmentLDPC(tbCrc, info.BGN);
    codedCBs = nrLDPCEncode(cbs, info.BGN);
    codedBits = nrRateMatchLDPC(codedCBs, cfg.codedBitsPerFrame, cfg.ldpc.rv, 'BPSK', 1);
    codedBits = int8(codedBits(:));

    meta.bgn = info.BGN;
    meta.tbCRCPolynomial = cfg.ldpc.crcPolynomial;
    meta.tbCRCLength = numel(tbCrc);
    meta.codeBlockInfo = info;
else
    warn_ldpc_encode_fallback_once(cfg);
    fallbackBits = convenc(double(txBits), cfg.trellis);
    fallbackBits = int8(fallbackBits(:));

    if numel(fallbackBits) < cfg.codedBitsPerFrame
        fallbackBits(end + 1:cfg.codedBitsPerFrame, 1) = 0;
    else
        fallbackBits = fallbackBits(1:cfg.codedBitsPerFrame);
    end

    codedBits = fallbackBits;
    meta.fallbackUsed = true;
    meta.bgn = [];
    meta.tbCRCPolynomial = '';
    meta.tbCRCLength = numel(txBits);
    meta.codeBlockInfo = struct();
end

function warn_ldpc_encode_fallback_once(cfg)
persistent warned;
if isempty(warned) || ~warned
    warning('nrldpc_encode_frame:Fallback', ...
        ['5G Toolbox unavailable. Falling back to convolutional coding. ' ...
         '%s'], cfg.ldpc.todoFallback);
    warned = true;
end
end

end
