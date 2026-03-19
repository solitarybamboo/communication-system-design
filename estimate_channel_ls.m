function Hhat = estimate_channel_ls(rxGrid1, rxGrid2, txGrid1, txGrid2, pilotIdx)

Nfft = size(rxGrid1, 1);
pilotRx = extract_pilots(rxGrid1, rxGrid2, pilotIdx);

pilotTx1 = txGrid1(pilotIdx, 1);
pilotTx2 = txGrid2(pilotIdx, 2);
y11 = squeeze(pilotRx(1, 1, :));
y21 = squeeze(pilotRx(2, 1, :));
y12 = squeeze(pilotRx(1, 2, :));
y22 = squeeze(pilotRx(2, 2, :));

Hpilot = zeros(2, 2, numel(pilotIdx));
Hpilot(1, 1, :) = y11 ./ pilotTx1;
Hpilot(2, 1, :) = y21 ./ pilotTx1;
Hpilot(1, 2, :) = y12 ./ pilotTx2;
Hpilot(2, 2, :) = y22 ./ pilotTx2;

Hhat = zeros(2, 2, Nfft);
subcarrierAxis = 1:Nfft;

for rx = 1:2
    for tx = 1:2
        pilotValues = squeeze(Hpilot(rx, tx, :)).';
        Hhat(rx, tx, :) = interp1(pilotIdx, pilotValues, subcarrierAxis, 'linear', 'extrap');
    end
end

end
