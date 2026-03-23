function llr = calc_llr_bpsk(symHat, metric1, metric2, varargin)

% Backward-compatible interface:
%   Old style: llr = calc_llr_bpsk(symHat, effGain, noiseVar)
%   New style: llr = calc_llr_bpsk(symHat, postSINR, eqNoiseVar, llrMode)

if nargin <= 3
    effGain = metric1;
    noiseVar = metric2;
    effVar = noiseVar ./ max(effGain, eps);
    llr = 2 * real(symHat) ./ max(effVar, eps);
else
    postSINR = metric1;
    eqNoiseVar = metric2;
    llrMode = varargin{1};

    switch lower(llrMode)
        case 'maxlog'
            % 5G LDPC decoder follows the convention: positive LLR means bit 0
            % is more likely. In this project BPSK maps 0 -> -1 and 1 -> +1,
            % so the sign must be inverted relative to the legacy Viterbi path.
            llr = -2 * real(symHat) ./ max(eqNoiseVar, eps);
        otherwise
            llr = 2 * real(symHat) .* max(postSINR, eps);
    end
end

llr = llr(:);

end
