function llr = calc_llr_bpsk(symHat, effGain, noiseVar)

effVar = noiseVar ./ max(effGain, eps);
llr = 2 * real(symHat) ./ max(effVar, eps);
llr = llr(:);

end
