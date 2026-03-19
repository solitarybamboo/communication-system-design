function [symHat, effGain] = alamouti_decode_2rx(y11, y12, y21, y22, H, noiseVar, detector)

y11 = y11(:);
y12 = y12(:);
y21 = y21(:);
y22 = y22(:);
numTone = numel(y11);

symHat = zeros(2 * numTone, 1);
effGain = zeros(2 * numTone, 1);

for k = 1:numTone
    h11 = H(1, 1, k);
    h12 = H(1, 2, k);
    h21 = H(2, 1, k);
    h22 = H(2, 2, k);

    z1 = conj(h11) * y11(k) + h12 * conj(y12(k)) + ...
         conj(h21) * y21(k) + h22 * conj(y22(k));
    z2 = conj(h12) * y11(k) - h11 * conj(y12(k)) + ...
         conj(h22) * y21(k) - h21 * conj(y22(k));

    gain = abs(h11)^2 + abs(h12)^2 + abs(h21)^2 + abs(h22)^2;
    if strcmpi(detector, 'mmse')
        denom = gain + noiseVar;
    else
        denom = gain + eps;
    end

    symHat(2 * k - 1) = z1 / denom;
    symHat(2 * k) = z2 / denom;
    effGain(2 * k - 1:2 * k) = gain;
end

end
