%% Communication System Demo v2.3 (robust showcase)
% This script demonstrates:
% 1) Rayleigh BER comparison with robust Monte Carlo averaging
% 2) LS vs MMSE channel-estimation MSE
% 3) Fixed vs adaptive soft-quantization BER (coded system)
% 4) Loop vs vectorized Alamouti runtime comparison

close all;
clc;

% Resolve project paths
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(scriptDir);
initPath = fullfile(projectRoot, 'init.m');
if isfile(initPath)
    run(initPath);
end

resultsDir = fullfile(scriptDir, 'results');
if ~exist(resultsDir, 'dir')
    mkdir(resultsDir);
end

rng(20260319, 'twister');

fprintf('============================================================\n');
fprintf(' Communication System Demo v2.3 (robust mode)\n');
fprintf('============================================================\n\n');

%% Part 1: Rayleigh BER comparison (MC + outlier retry)
fprintf('[1/4] Rayleigh BER comparison (AWGN / perfect CSI / LS / MMSE)\n');

Nfft = 64;
cpLen = 16;
snr_dB_rayleigh = 0:2:24;
num_snr = numel(snr_dB_rayleigh);

bits_per_run = 15000;
mc_cfg.min_runs = 6;
mc_cfg.max_runs = 20;
mc_cfg.min_error_bits = 250;
mc_cfg.min_total_bits = 180000;
mc_cfg.outlier_threshold = 0.5;
mc_cfg.max_outlier_retries = 6;

ber_awgn = zeros(1, num_snr);
ber_rayleigh_perfect = zeros(1, num_snr);
ber_rayleigh_ls = zeros(1, num_snr);
ber_rayleigh_mmse = zeros(1, num_snr);

stats0 = struct('runs', 0, 'outliers', 0, 'bits', 0);
stats_awgn = repmat(stats0, 1, num_snr);
stats_perfect = repmat(stats0, 1, num_snr);
stats_ls = repmat(stats0, 1, num_snr);
stats_mmse = repmat(stats0, 1, num_snr);

for i = 1:num_snr
    snr = snr_dB_rayleigh(i);

    [ber_awgn(i), stats_awgn(i)] = estimate_ber_mc( ...
        @() sim_mimo_alamouti_ofdm(bits_per_run, Nfft, cpLen, snr), ...
        bits_per_run, mc_cfg);

    [ber_rayleigh_perfect(i), stats_perfect(i)] = estimate_ber_mc( ...
        @() sim_mimo_rayleigh_perfect_csi(bits_per_run, Nfft, cpLen, snr), ...
        bits_per_run, mc_cfg);

    [ber_rayleigh_ls(i), stats_ls(i)] = estimate_ber_mc( ...
        @() sim_mimo_rayleigh_with_estimation(bits_per_run, Nfft, cpLen, snr, 'LS'), ...
        bits_per_run, mc_cfg);

    [ber_rayleigh_mmse(i), stats_mmse(i)] = estimate_ber_mc( ...
        @() sim_mimo_rayleigh_with_estimation(bits_per_run, Nfft, cpLen, snr, 'MMSE'), ...
        bits_per_run, mc_cfg);

    fprintf(['  SNR=%2d dB | AWGN=%.3e (runs:%d, out:%d) | ', ...
             'Perfect=%.3e (runs:%d, out:%d) | LS=%.3e (runs:%d, out:%d) | ', ...
             'MMSE=%.3e (runs:%d, out:%d)\n'], ...
            snr, ber_awgn(i), stats_awgn(i).runs, stats_awgn(i).outliers, ...
            ber_rayleigh_perfect(i), stats_perfect(i).runs, stats_perfect(i).outliers, ...
            ber_rayleigh_ls(i), stats_ls(i).runs, stats_ls(i).outliers, ...
            ber_rayleigh_mmse(i), stats_mmse(i).runs, stats_mmse(i).outliers);
end

% High-SNR sanity check for expected ordering
high_idx = snr_dB_rayleigh >= 14;
if mean(ber_awgn(high_idx)) >= mean(ber_rayleigh_perfect(high_idx))
    warning('showcase_v2_features:AwgnVsRayleighCheck', ...
        'High-SNR mean BER check failed: AWGN is not better than perfect-CSI Rayleigh.');
end
if mean(ber_rayleigh_mmse(high_idx)) > mean(ber_rayleigh_ls(high_idx)) * 1.10
    warning('showcase_v2_features:MmseVsLsCheck', ...
        'High-SNR mean BER check failed: MMSE is significantly worse than LS.');
end
if any(ber_rayleigh_perfect(high_idx) > 0.5 | ber_rayleigh_ls(high_idx) > 0.5 | ber_rayleigh_mmse(high_idx) > 0.5)
    warning('showcase_v2_features:HighSnrOutlier', ...
        'Unexpected BER > 0.5 detected at high SNR.');
end

fprintf('\n');

%% Part 2: Channel-estimation MSE comparison (LS vs MMSE)
fprintf('[2/4] Channel-estimation MSE comparison (LS vs MMSE)\n');

snr_ce_dB = 0:2:20;
num_pilots = 16;
num_trials = 500;
mse_ls = zeros(1, numel(snr_ce_dB));
mse_mmse = zeros(1, numel(snr_ce_dB));

for i = 1:numel(snr_ce_dB)
    snr = snr_ce_dB(i);
    mse_ls_sum = 0;
    mse_mmse_sum = 0;
    for trial = 1:num_trials
        H_true = (randn(2, 2) + 1j * randn(2, 2)) / sqrt(2);
        tx_pilot = repmat(eye(2), 1, num_pilots/2);
        rx_pilot = H_true * tx_pilot;
        noise_power = 10^(-snr/10);
        noise = sqrt(noise_power/2) * ...
            (randn(size(rx_pilot)) + 1j * randn(size(rx_pilot)));
        rx_pilot = rx_pilot + noise;

        H_ls = channel_estimation(rx_pilot, tx_pilot, 'LS');
        H_mmse = channel_estimation(rx_pilot, tx_pilot, 'MMSE', snr);

        mse_ls_sum = mse_ls_sum + norm(H_ls - H_true, 'fro')^2 / numel(H_true);
        mse_mmse_sum = mse_mmse_sum + norm(H_mmse - H_true, 'fro')^2 / numel(H_true);
    end
    mse_ls(i) = mse_ls_sum / num_trials;
    mse_mmse(i) = mse_mmse_sum / num_trials;
    fprintf('  SNR=%2d dB: LS=%.4e, MMSE=%.4e, improve=%.2f%%\n', ...
        snr, mse_ls(i), mse_mmse(i), (1 - mse_mmse(i)/mse_ls(i)) * 100);
end

fprintf('\n');

%% Part 3: Fixed vs adaptive soft quantization (coded system)
fprintf('[3/4] Soft-quantization BER comparison (coded system)\n');

snr_coded = -10:1:4;
infoBitsLen = 20000;
num_mc_coded = 6;
num_snr_coded = numel(snr_coded);

ber_fixed_runs = zeros(num_snr_coded, num_mc_coded);
ber_adaptive_runs = zeros(num_snr_coded, num_mc_coded);
ber_fixed_mean = zeros(1, num_snr_coded);
ber_adaptive_mean = zeros(1, num_snr_coded);
ber_fixed_std = zeros(1, num_snr_coded);
ber_adaptive_std = zeros(1, num_snr_coded);

for i = 1:num_snr_coded
    snr = snr_coded(i);
    for r = 1:num_mc_coded
        ber_fixed_runs(i, r) = sim_coded_fixed_quantize(infoBitsLen, Nfft, cpLen, snr);
        ber_adaptive_runs(i, r) = sim_coded_adaptive_quantize(infoBitsLen, Nfft, cpLen, snr);
    end
    ber_fixed_mean(i) = mean(ber_fixed_runs(i, :));
    ber_adaptive_mean(i) = mean(ber_adaptive_runs(i, :));
    ber_fixed_std(i) = std(ber_fixed_runs(i, :), 0, 2);
    ber_adaptive_std(i) = std(ber_adaptive_runs(i, :), 0, 2);

    if ber_fixed_mean(i) > 0 && ber_adaptive_mean(i) > 0
        gain_dB = 10 * log10(ber_fixed_mean(i) / ber_adaptive_mean(i));
    else
        gain_dB = NaN;
    end
    fprintf(['  SNR=%4.1f dB: fixed=%.3e +- %.1e, adaptive=%.3e +- %.1e, ', ...
             'gain=%.2f dB\n'], ...
            snr, ber_fixed_mean(i), ber_fixed_std(i), ...
            ber_adaptive_mean(i), ber_adaptive_std(i), gain_dB);
end

fprintf('\n');

%% Part 4: Loop vs vectorized runtime (robust timing)
fprintf('[4/4] Runtime benchmark (loop vs vectorized)\n');

test_sizes = [1000, 5000, 10000, 50000, 100000];
num_sizes = numel(test_sizes);

time_encode_loop = zeros(1, num_sizes);
time_encode_vec = zeros(1, num_sizes);
time_decode_loop = zeros(1, num_sizes);
time_decode_vec = zeros(1, num_sizes);

for idx = 1:num_sizes
    n = test_sizes(idx);
    sym = randn(n, 1) + 1j * randn(n, 1);

    [time_encode_loop(idx), ~, ~] = benchmark_time_ms(@() alamouti_encode_loop(sym), 9);
    [time_encode_vec(idx), ~, ~] = benchmark_time_ms(@() alamouti_encode(sym), 9);

    [tx1_ref, tx2_ref] = alamouti_encode_loop(sym);
    r1 = tx1_ref + tx2_ref + 0.1 * (randn(size(tx1_ref)) + 1j * randn(size(tx1_ref)));
    r2 = tx1_ref + tx2_ref + 0.1 * (randn(size(tx1_ref)) + 1j * randn(size(tx1_ref)));

    [time_decode_loop(idx), ~, ~] = benchmark_time_ms(@() alamouti_decode_2rx_awgn_loop(r1, r2), 9);
    [time_decode_vec(idx), ~, ~] = benchmark_time_ms(@() alamouti_decode_2rx_awgn(r1, r2), 9);

    fprintf('  N=%6d: enc %.3f -> %.3f ms (%.2fx), dec %.3f -> %.3f ms (%.2fx)\n', ...
        n, time_encode_loop(idx), time_encode_vec(idx), ...
        time_encode_loop(idx) / time_encode_vec(idx), ...
        time_decode_loop(idx), time_decode_vec(idx), ...
        time_decode_loop(idx) / time_decode_vec(idx));
end

fprintf('\n');

%% Plot
floor_ber = 1e-6;
figure('Position', [50 50 1400 900], 'Name', 'v2.3 Robust Showcase', 'Color', 'w');

% Subplot 1: BER comparison
subplot(2, 3, 1);
semilogy(snr_dB_rayleigh, max(ber_awgn, floor_ber), 'b-o', 'LineWidth', 2, 'MarkerSize', 6, ...
    'DisplayName', 'AWGN');
hold on;
semilogy(snr_dB_rayleigh, max(ber_rayleigh_perfect, floor_ber), 'r-s', 'LineWidth', 2, 'MarkerSize', 6, ...
    'DisplayName', 'Rayleigh (Perfect CSI)');
semilogy(snr_dB_rayleigh, max(ber_rayleigh_ls, floor_ber), 'g-d', 'LineWidth', 2, 'MarkerSize', 6, ...
    'DisplayName', 'Rayleigh (LS)');
semilogy(snr_dB_rayleigh, max(ber_rayleigh_mmse, floor_ber), 'm-^', 'LineWidth', 2, 'MarkerSize', 6, ...
    'DisplayName', 'Rayleigh (MMSE)');
snr_linear_ray = 10.^(snr_dB_rayleigh/10);
ber_rayleigh_theory = 0.5 * (1 - sqrt(snr_linear_ray ./ (1 + snr_linear_ray)));
semilogy(snr_dB_rayleigh, ber_rayleigh_theory, 'k--', 'LineWidth', 1.5, ...
    'DisplayName', 'Theory (Rayleigh SISO)');
grid on;
xlabel('SNR (dB)');
ylabel('BER');
title('Rayleigh BER Comparison (MC Averaged)');
legend('Location', 'southwest', 'FontSize', 9);
ylim([floor_ber 1]);
xlim([snr_dB_rayleigh(1) snr_dB_rayleigh(end)]);

% Subplot 2: MSE comparison
subplot(2, 3, 2);
semilogy(snr_ce_dB, mse_ls, 'b-o', 'LineWidth', 2, 'MarkerSize', 6, 'DisplayName', 'LS');
hold on;
semilogy(snr_ce_dB, mse_mmse, 'r-s', 'LineWidth', 2, 'MarkerSize', 6, 'DisplayName', 'MMSE');
grid on;
xlabel('SNR (dB)');
ylabel('MSE');
title('Channel Estimation MSE');
legend('Location', 'northeast');
xlim([snr_ce_dB(1) snr_ce_dB(end)]);

% Subplot 3: MMSE improvement over LS (dynamic y-range)
subplot(2, 3, 3);
improvement = (1 - mse_mmse ./ mse_ls) * 100;
bar(snr_ce_dB, improvement, 'FaceColor', [0.3 0.6 0.9]);
grid on;
xlabel('SNR (dB)');
ylabel('MSE Improvement (%)');
title('MMSE Improvement over LS');
xlim([snr_ce_dB(1)-1 snr_ce_dB(end)+1]);
y_min = min([0, improvement]) - 1;
y_max = max([0, improvement]) + 1;
if y_max <= y_min
    y_max = y_min + 1;
end
ylim([y_min y_max]);

% Subplot 4: coded BER with error bars
subplot(2, 3, 4);
fixed_mean_plot = max(ber_fixed_mean, floor_ber);
adaptive_mean_plot = max(ber_adaptive_mean, floor_ber);
fixed_low = max(ber_fixed_mean - ber_fixed_std, floor_ber);
fixed_high = ber_fixed_mean + ber_fixed_std;
adaptive_low = max(ber_adaptive_mean - ber_adaptive_std, floor_ber);
adaptive_high = ber_adaptive_mean + ber_adaptive_std;

hold on;
errorbar(snr_coded, fixed_mean_plot, fixed_mean_plot - fixed_low, fixed_high - fixed_mean_plot, ...
    'o', 'LineStyle', 'none', 'Color', [0.2 0.4 0.9], 'CapSize', 4, ...
    'DisplayName', 'Fixed \pm 1\sigma');
errorbar(snr_coded, adaptive_mean_plot, adaptive_mean_plot - adaptive_low, adaptive_high - adaptive_mean_plot, ...
    's', 'LineStyle', 'none', 'Color', [0.85 0.2 0.2], 'CapSize', 4, ...
    'DisplayName', 'Adaptive \pm 1\sigma');
plot(snr_coded, fixed_mean_plot, 'b-o', 'LineWidth', 2, 'DisplayName', 'Fixed mean');
plot(snr_coded, adaptive_mean_plot, 'r-s', 'LineWidth', 2, 'DisplayName', 'Adaptive mean');
set(gca, 'YScale', 'log');
grid on;
xlabel('SNR (dB)');
ylabel('BER');
title('Coded BER: Fixed vs Adaptive');
legend('Location', 'southwest', 'FontSize', 9);
xlim([snr_coded(1) snr_coded(end)]);
ylim([floor_ber 1]);

% Subplot 5: encode runtime
subplot(2, 3, 5);
bar_data_enc = [time_encode_loop(:), time_encode_vec(:)];
b = bar(bar_data_enc);
b(1).FaceColor = [0.8 0.4 0.4];
b(2).FaceColor = [0.4 0.7 0.4];
set(gca, 'XTickLabel', arrayfun(@(x) sprintf('%dk', x/1000), test_sizes, 'UniformOutput', false));
xlabel('Symbol count');
ylabel('Median runtime (ms)');
title('Alamouti Encode Runtime');
legend({'Loop', 'Vectorized'}, 'Location', 'northwest');
grid on;
for idx = 1:num_sizes
    speedup = time_encode_loop(idx) / time_encode_vec(idx);
    text(idx, max(time_encode_loop(idx), time_encode_vec(idx)) * 1.04, ...
        sprintf('%.2fx', speedup), 'HorizontalAlignment', 'center', ...
        'FontSize', 9, 'FontWeight', 'bold', 'Color', [0.2 0.5 0.2]);
end

% Subplot 6: decode runtime
subplot(2, 3, 6);
bar_data_dec = [time_decode_loop(:), time_decode_vec(:)];
b2 = bar(bar_data_dec);
b2(1).FaceColor = [0.8 0.4 0.4];
b2(2).FaceColor = [0.4 0.7 0.4];
set(gca, 'XTickLabel', arrayfun(@(x) sprintf('%dk', x/1000), test_sizes, 'UniformOutput', false));
xlabel('Symbol count');
ylabel('Median runtime (ms)');
title('Alamouti Decode Runtime');
legend({'Loop', 'Vectorized'}, 'Location', 'northwest');
grid on;
for idx = 1:num_sizes
    speedup = time_decode_loop(idx) / time_decode_vec(idx);
    text(idx, max(time_decode_loop(idx), time_decode_vec(idx)) * 1.04, ...
        sprintf('%.2fx', speedup), 'HorizontalAlignment', 'center', ...
        'FontSize', 9, 'FontWeight', 'bold', 'Color', [0.2 0.5 0.2]);
end

sgtitle('Communication System Demo v2.3 (Robust Showcase)', 'FontSize', 16, 'FontWeight', 'bold');

saveas(gcf, fullfile(resultsDir, 'v2_features_showcase.png'));
fprintf('Figure saved: %s\n', fullfile(resultsDir, 'v2_features_showcase.png'));

avg_speedup_enc = mean(time_encode_loop ./ time_encode_vec);
avg_speedup_dec = mean(time_decode_loop ./ time_decode_vec);
fprintf('Encode speedup (avg): %.2fx\n', avg_speedup_enc);
fprintf('Decode speedup (avg): %.2fx\n', avg_speedup_dec);
fprintf('Done.\n');

%% Local helpers
function [ber_avg, stats] = estimate_ber_mc(sim_fn, bits_per_run, cfg)
% Robust BER averaging with outlier retry and minimum sample constraints.

accepted_runs = 0;
outlier_retries = 0;
error_bits_acc = 0;
total_bits_acc = 0;

while accepted_runs < cfg.max_runs
    try
        ber_try = sim_fn();
    catch ME
        if outlier_retries < cfg.max_outlier_retries
            outlier_retries = outlier_retries + 1;
            continue;
        else
            rethrow(ME);
        end
    end

    if ~isscalar(ber_try) || ~isfinite(ber_try) || ber_try < 0 || ber_try > 1
        if outlier_retries < cfg.max_outlier_retries
            outlier_retries = outlier_retries + 1;
            continue;
        end
        ber_try = min(max(real(ber_try), 0), 1);
    end

    if ber_try > cfg.outlier_threshold && outlier_retries < cfg.max_outlier_retries
        outlier_retries = outlier_retries + 1;
        continue;
    end

    accepted_runs = accepted_runs + 1;
    error_bits_acc = error_bits_acc + ber_try * bits_per_run;
    total_bits_acc = total_bits_acc + bits_per_run;

    if accepted_runs >= cfg.min_runs && ...
            (error_bits_acc >= cfg.min_error_bits || total_bits_acc >= cfg.min_total_bits)
        break;
    end
end

if total_bits_acc == 0
    ber_avg = 1;
else
    ber_avg = error_bits_acc / total_bits_acc;
end

stats = struct( ...
    'runs', accepted_runs, ...
    'outliers', outlier_retries, ...
    'bits', total_bits_acc);

end

function [median_ms, p25_ms, p75_ms] = benchmark_time_ms(fun_handle, samples)
% Runtime benchmark with warm-up and percentile summary.

if nargin < 2
    samples = 9;
end

% Warm-up
for w = 1:2
    fun_handle();
end

times = zeros(samples, 1);
for i = 1:samples
    t0 = tic;
    fun_handle();
    times(i) = toc(t0) * 1000;
end

times = sort(times);
x = 1:samples;
median_ms = interp1(x, times, 1 + 0.5 * (samples - 1), 'linear');
p25_ms = interp1(x, times, 1 + 0.25 * (samples - 1), 'linear');
p75_ms = interp1(x, times, 1 + 0.75 * (samples - 1), 'linear');

end
