
function Hout = refine_csi_lmmse2d(Hin, cfg)
% 工程版二维 LMMSE/Wiener 风格平滑
[Nfft, numSym, nRx, nTx] = size(Hin);
Hout = complex(zeros(size(Hin)));

Lf = 5;
Lt = 2;
alphaF = 1.5;
alphaT = 1.0;

kf = -Lf:Lf;
kt = -Lt:Lt;
wf = exp(-abs(kf)/alphaF);
wt = exp(-abs(kt)/alphaT);
wf = wf / sum(wf);
wt = wt / sum(wt);

for r = 1:nRx
    for t = 1:nTx
        Htmp = squeeze(Hin(:,:,r,t));
        realSm = conv2(conv2(real(Htmp), wf(:), 'same'), wt(:).', 'same');
        imagSm = conv2(conv2(imag(Htmp), wf(:), 'same'), wt(:).', 'same');
        Hout(:,:,r,t) = complex(realSm, imagSm);
    end
end
end
