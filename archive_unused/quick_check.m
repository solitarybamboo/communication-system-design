cfg = default_sim_config();
cfg.maxFrames = 6;
cfg.minErrorBits = 40;
cfg.minBlockErrors = 3;

snrVec = [-2 4 10];
cases = [
    struct('name','Baseline-Conv-LS-ZF','codec','conv','coded',true,'interleaved',true,'soft',true,'csiMode','ls','detector','zf','llrMode','approx')
    struct('name','Baseline-Conv-LS-MMSE','codec','conv','coded',true,'interleaved',true,'soft',true,'csiMode','ls','detector','mmse','llrMode','approx')
    struct('name','NRLDPC-Ideal-MMSE','codec','nrldpc','coded',true,'interleaved',true,'soft',true,'csiMode','ideal','detector','mmse','llrMode','maxlog')
    struct('name','NRLDPC-LS-MMSE','codec','nrldpc','coded',true,'interleaved',true,'soft',true,'csiMode','ls','detector','mmse','llrMode','maxlog')
    struct('name','NRLDPC-LMMSE2D-ZF','codec','nrldpc','coded',true,'interleaved',true,'soft',true,'csiMode','lmmse2d','detector','zf','llrMode','maxlog')
    struct('name','NRLDPC-LMMSE2D-MMSE','codec','nrldpc','coded',true,'interleaved',true,'soft',true,'csiMode','lmmse2d','detector','mmse','llrMode','maxlog')
];

rows = repmat(struct('Case',"",'SNR_dB',0,'BER',0,'BLER',0,'NMSE',0,'Frames',0), 0, 1);
for ic = 1:numel(cases)
    for is = 1:numel(snrVec)
        fprintf('Running %s at %d dB...\n', cases(ic).name, snrVec(is));
        result = sim_mimo_stbc_ofdm(cfg, snrVec(is), cases(ic));
        row = struct();
        row.Case = string(cases(ic).name);
        row.SNR_dB = snrVec(is);
        row.BER = result.ber;
        row.BLER = result.bler;
        row.NMSE = result.nmse;
        row.Frames = result.frames;
        rows(end + 1, 1) = row; %#ok<SAGROW>
    end
end

T = struct2table(rows);
disp(T);
writetable(T, fullfile('results','quick_check_results.csv'));
