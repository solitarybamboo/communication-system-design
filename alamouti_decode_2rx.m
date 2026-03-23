function [symHat, postSINR, eqNoiseVar] = alamouti_decode_2rx(y11, y12, y21, y22, H1, H2, noiseVar, detector)

% Inputs:
%   y11,y12,y21,y22 - Received REs on one subcarrier over two OFDM symbols
%   H1,H2           - 2x2 channel matrices for the 1st and 2nd OFDM symbol
%   noiseVar        - Frequency-domain noise variance per receive branch
%   detector        - 'zf' or 'mmse'
%
% Outputs:
%   symHat          - 2x1 vector estimating the original BPSK symbols
%   postSINR        - 2x1 post-equalization SINR estimate for max-log LLR
%   eqNoiseVar      - 2x1 equivalent noise variance after equalization

Heq = [
    H1(1, 1) / sqrt(2),              H1(1, 2) / sqrt(2)
    H1(2, 1) / sqrt(2),              H1(2, 2) / sqrt(2)
    conj(H2(1, 2)) / sqrt(2),       -conj(H2(1, 1)) / sqrt(2)
    conj(H2(2, 2)) / sqrt(2),       -conj(H2(2, 1)) / sqrt(2)
];

yEq = [y11; y21; conj(y12); conj(y22)];

switch lower(detector)
    case 'zf'
        W = pinv(Heq);
    otherwise
        W = (Heq' * Heq + noiseVar * eye(2)) \ Heq';
end

effectiveChannel = W * Heq;
rawEstimate = W * yEq;

symHat = complex(zeros(2, 1));
postSINR = zeros(2, 1);
eqNoiseVar = zeros(2, 1);

for streamIdx = 1:2
    gii = effectiveChannel(streamIdx, streamIdx);
    interferencePower = sum(abs(effectiveChannel(streamIdx, :)).^2) - abs(gii)^2;
    noiseEnhancement = noiseVar * sum(abs(W(streamIdx, :)).^2);
    denominator = interferencePower + noiseEnhancement + eps;

    postSINR(streamIdx) = abs(gii)^2 / denominator;
    eqNoiseVar(streamIdx) = 1 / max(postSINR(streamIdx), eps);

    if abs(gii) > eps
        symHat(streamIdx) = rawEstimate(streamIdx) / gii;
    else
        symHat(streamIdx) = rawEstimate(streamIdx);
    end
end

end
