function [bitsHat, blockError, decoderInfo] = nrldpc_decode_frame(llrValues, meta, cfg)

llrValues = double(llrValues(:));
decoderInfo = struct('crcError', false, 'cbCrcError', false, ...
    'actualIterations', [], 'fallbackUsed', meta.fallbackUsed);

if cfg.ldpc.use5GToolbox && ~meta.fallbackUsed
    rateRecovered = nrRateRecoverLDPC(llrValues, meta.transportBlockSize, ...
        cfg.ldpc.targetCodeRate, cfg.ldpc.rv, 'BPSK', 1);

    [decodedCBs, actualIterations] = nrLDPCDecode(rateRecovered, meta.bgn, ...
        cfg.ldpc.maxIterations, ...
        'Algorithm', cfg.ldpc.algorithm, ...
        'DecisionType', 'hard');

    [tbWithCRC, cbErr] = nrCodeBlockDesegmentLDPC(decodedCBs, meta.bgn, meta.tbCRCLength);
    [bitsHat, crcErr] = nrCRCDecode(tbWithCRC, meta.tbCRCPolynomial);

    bitsHat = int8(bitsHat(:));
    decoderInfo.crcError = any(crcErr ~= 0);
    decoderInfo.cbCrcError = any(cbErr ~= 0);
    decoderInfo.actualIterations = actualIterations;
    blockError = decoderInfo.crcError || decoderInfo.cbCrcError;
else
    warn_ldpc_decode_fallback_once(cfg);
    quantized = quantize_llr_for_viterbi(llrValues, cfg.nsoft);
    bitsHat = vitdec(quantized, cfg.trellis, cfg.tblen, 'trunc', 'soft', cfg.nsoft);
    bitsHat = int8(bitsHat(1:meta.transportBlockSize));
    blockError = false;
    decoderInfo.fallbackUsed = true;
end

function warn_ldpc_decode_fallback_once(cfg)
persistent warned;
if isempty(warned) || ~warned
    warning('nrldpc_decode_frame:Fallback', ...
        ['5G Toolbox unavailable. Falling back to soft Viterbi decoding. ' ...
         '%s'], cfg.ldpc.todoFallback);
    warned = true;
end
end

end
