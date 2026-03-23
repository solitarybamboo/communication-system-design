
function rxInfoBits = nrldpc_decode_wrapper(llrOrBits, meta, cfg)
if meta.useFallback
    dec = vitdec(-llrOrBits(:), meta.trellis, meta.tblen, 'trunc', 'unquant');
    rxInfoBits = logical(dec(1:meta.infoLen));
    return;
end

if exist('nrLDPCDecode', 'file') ~= 2
    error('当前环境没有 nrLDPCDecode，但 meta.useFallback=false，环境不一致。');
end

% 这里采用与编码端一致的简化版恢复：先把输入截/补到完整码长，再做 LDPC 译码
L = meta.fullCodewordLen;
llr = llrOrBits(:);
if numel(llr) >= L
    llr = llr(1:L);
else
    llr = [llr; zeros(L-numel(llr),1)];
end

% 统一把硬比特转换成近似 LLR
if all((llr == 0) | (llr == 1))
    llr = 5 * (1 - 2*double(llr));
end

dec = nrLDPCDecode(llr, meta.bgn, cfg.coding.ldpcMaxIter);
rxInfoBits = logical(dec(1:meta.infoLen));
end
