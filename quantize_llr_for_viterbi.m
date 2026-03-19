function softBits = quantize_llr_for_viterbi(llr, nsoft)

L = 2^nsoft - 1;
clipVal = 8;
llr = max(min(llr, clipVal), -clipVal);
softBits = round((llr + clipVal) / (2 * clipVal) * L);
softBits = max(min(softBits, L), 0);
softBits = softBits(:);

end
