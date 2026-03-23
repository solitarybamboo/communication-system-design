# Presentation Experiment Suite

Run the full presentation-oriented experiment pack:

```matlab
run_presentation_suite("quick")
run_presentation_suite("full")
```

Run a single experiment group:

```matlab
exp_stage_evolution("quick")
exp_coding_compare("quick")
exp_detector_compare("quick")
exp_channel_est_compare("quick")
exp_complexity_tradeoff("quick")
exp_robustness_3d("quick")
```

Regenerate plots from saved data:

```matlab
plot_presentation_suite(fullfile(pwd, "results", "presentation_suite_quick"))
plot_ber_waterfall(fullfile(pwd, "results", "presentation_suite_quick"))
plot_3d_surface(fullfile(pwd, "results", "presentation_suite_quick"))
```

Output structure:

- `results/presentation_suite_<mode>/raw_data`
- `results/presentation_suite_<mode>/summary_tables`
- `results/presentation_suite_<mode>/figures`
- `results/presentation_suite_<mode>/mat`
- `results/presentation_suite_<mode>/presentation_summary.md`
- `results/presentation_suite_<mode>/presentation_figure_guide.md`
