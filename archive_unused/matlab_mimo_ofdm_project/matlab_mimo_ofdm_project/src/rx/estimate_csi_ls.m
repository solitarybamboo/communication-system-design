
function Hhat = estimate_csi_ls(Y, X, cfg, pilotTx1, pilotTx2)
[Nfft, numSym, nRx] = size(Y);
nTx = cfg.tx.nTx;
Hhat = complex(zeros(Nfft, numSym, nRx, nTx));

pilotMask = cell(2,1);
pilotMask{1} = pilotTx1;
pilotMask{2} = pilotTx2;

for t = 1:nTx
    pm = pilotMask{t};
    for r = 1:nRx
        HlsSparse = complex(nan(Nfft, numSym));
        for s = 1:numSym
            pos = find(pm(:,s));
            if isempty(pos)
                continue;
            end
            xpilot = X(pos, s, t);
            ypilot = Y(pos, s, r);
            good = abs(xpilot) > 0;
            HlsSparse(pos(good), s) = ypilot(good) ./ xpilot(good);
        end

        Hfull = complex(zeros(Nfft, numSym));
        for s = 1:numSym
            pos = find(~isnan(HlsSparse(:,s)));
            vals = HlsSparse(pos, s);
            if isempty(pos)
                if s > 1
                    Hfull(:,s) = Hfull(:,s-1);
                else
                    Hfull(:,s) = zeros(Nfft,1);
                end
            elseif numel(pos) == 1
                Hfull(:,s) = vals(1) * ones(Nfft,1);
            else
                Hfull(:,s) = interp1(pos, vals, (1:Nfft).', 'linear', 'extrap');
            end
        end
        Hhat(:,:,r,t) = Hfull;
    end
end
end
