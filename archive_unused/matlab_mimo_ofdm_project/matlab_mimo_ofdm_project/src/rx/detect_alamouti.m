
function [eqSym, llr] = detect_alamouti(Y, Hhat, noiseVar, cfg, dataMask)
[Nfft, numSym, nRx] = size(Y);
numPairs = numSym / 2;
numDataCarriers = nnz(dataMask);
numOut = numPairs * numDataCarriers * 2;

eqSym = complex(zeros(numOut,1));
llr = zeros(numOut,1);
outIdx = 1;

for p = 1:numPairs
    s1 = 2*p - 1;
    s2 = 2*p;
    for k = 1:Nfft
        if ~dataMask(k)
            continue;
        end

        yStack = [];
        G = [];
        for r = 1:nRx
            h1 = mean([Hhat(k,s1,r,1), Hhat(k,s2,r,1)]);
            h2 = mean([Hhat(k,s1,r,2), Hhat(k,s2,r,2)]);

            y1 = Y(k,s1,r);
            y2 = Y(k,s2,r);
            yStack = [yStack; y1; conj(y2)]; %#ok<AGROW>
            G = [G; h1/sqrt(2), h2/sqrt(2); conj(h2)/sqrt(2), -conj(h1)/sqrt(2)]; %#ok<AGROW>
        end

        switch upper(cfg.rx.detector)
            case 'ZF'
                shat = pinv(G) * yStack;
                postVar = noiseVar;
            case 'MMSE'
                shat = (G' * G + noiseVar * eye(2)) \ (G' * yStack);
                W = (G' * G + noiseVar * eye(2)) \ G';
                C = W * (noiseVar * eye(size(G,1))) * W';
                postVar = max(real(mean(diag(C))), noiseVar/10);
            otherwise
                error('未知检测器');
        end

        eqSym(outIdx:outIdx+1) = shat;
        llr(outIdx) = 2 * real(shat(1)) / max(postVar, eps);
        llr(outIdx+1) = 2 * real(shat(2)) / max(postVar, eps);
        outIdx = outIdx + 2;
    end
end
end
