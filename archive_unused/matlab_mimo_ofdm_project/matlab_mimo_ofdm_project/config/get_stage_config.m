
function cfg = get_stage_config(stage)
cfg = default_config();

switch stage
    case 1
        cfg.expName = 'Stage1-OFDM-Alamouti-AWGN';
        cfg.general.numFrames = 60;
        cfg.pilot.enable = false;
        cfg.channel.model = 'awgn';
        cfg.coding.type = 'none';
        cfg.interleaver.enable = false;
        cfg.rx.csiType = 'Ideal';
        cfg.rx.detector = 'ZF';
        cfg.rx.decoderInput = 'hard';

    case 2
        cfg.expName = 'Stage2-Conv-HardViterbi';
        cfg.general.numFrames = 80;
        cfg.pilot.enable = false;
        cfg.channel.model = 'flatRayleigh';
        cfg.coding.type = 'conv';
        cfg.interleaver.enable = false;
        cfg.rx.csiType = 'Ideal';
        cfg.rx.detector = 'ZF';
        cfg.rx.decoderInput = 'hard';

    case 3
        cfg.expName = 'Stage3-Conv-SoftViterbi';
        cfg.general.numFrames = 80;
        cfg.pilot.enable = false;
        cfg.channel.model = 'flatRayleigh';
        cfg.coding.type = 'conv';
        cfg.interleaver.enable = false;
        cfg.rx.csiType = 'Ideal';
        cfg.rx.detector = 'MMSE';
        cfg.rx.decoderInput = 'soft';

    case 4
        cfg.expName = 'Stage4-FullRx-LS-MMSE';
        cfg.general.numFrames = 100;
        cfg.pilot.enable = true;
        cfg.channel.model = 'freqSelectiveMIMO';
        cfg.coding.type = 'conv';
        cfg.interleaver.enable = true;
        cfg.rx.csiType = 'LS';
        cfg.rx.detector = 'MMSE';
        cfg.rx.decoderInput = 'soft';

    case 5
        cfg.expName = 'Stage5-LMMSE2D-NRLDPC-MMSE';
        cfg.general.numFrames = 120;
        cfg.pilot.enable = true;
        cfg.channel.model = 'freqSelectiveMIMO';
        cfg.coding.type = 'nrldpc';
        cfg.interleaver.enable = true;
        cfg.rx.csiType = 'LMMSE2D';
        cfg.rx.detector = 'MMSE';
        cfg.rx.decoderInput = 'soft';

    otherwise
        error('未知 stage = %d', stage);
end
end
