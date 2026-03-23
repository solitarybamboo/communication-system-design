
function [codedBits, meta] = nrldpc_encode_wrapper(infoBits, targetLen)
meta = struct();
meta.useFallback = false;
meta.targetLen = targetLen;
meta.infoLen = numel(infoBits);

if exist('nrLDPCEncode', 'file') == 2 && exist('nrLDPCDecode', 'file') == 2
    % 简化版 NR-LDPC 路径：采用 base graph 2，随后裁剪/补零匹配目标长度
    bgn = 2;
    K = numel(infoBits);
    ZcCand = [2 3 4 5 6 8 9 10 12 16 18 20 24 25 26 27 30 32 36 40 44 45 48 50 52 54 56 60 64 72 75 80 81 84 88 90 96 100 104 108 112 120 128 132 135 144 150 160 162 168 176 180 192 200 208 216 224 240 256 264 270 288 300 320 324 336 352 360 384];
    Kcb = 10 * ZcCand;
    [~,idx] = min(abs(Kcb - K));
    Zc = ZcCand(idx);
    Kldpc = 10 * Zc;
    padLen = max(Kldpc - K, 0);
    cbs = [infoBits(:); zeros(padLen,1)];
    c = nrLDPCEncode(cbs, bgn);
    codedBits = fit_len_bits(c(:), targetLen);
    meta.useFallback = false;
    meta.bgn = bgn;
    meta.Zc = Zc;
    meta.padLen = padLen;
    meta.fullCodewordLen = numel(c(:));
else
    warning('未检测到 5G Toolbox，NR-LDPC 自动回退到卷积码。');
    trellis = poly2trellis(7, [171 133]);
    codedBits = convenc(infoBits(:), trellis);
    codedBits = fit_len_bits(codedBits, targetLen);
    meta.useFallback = true;
    meta.trellis = trellis;
    meta.tblen = 35;
end
end
