cfg=default_sim_config;
txBits=int8(randi([0 1],cfg.ldpc.transportBlockSize,1));
[codedBits, meta]=nrldpc_encode_frame(txBits,cfg);
llr = 20*(1 - 2*double(codedBits));
[bitsHat, blockError, decoderInfo] = nrldpc_decode_frame(llr, meta, cfg);
disp([sum(bitsHat~=txBits) numel(txBits) blockError]);
disp(decoderInfo);
