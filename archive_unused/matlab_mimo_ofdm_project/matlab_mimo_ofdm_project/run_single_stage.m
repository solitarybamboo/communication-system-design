
function result = run_single_stage(stage)
init_paths();
cfg = get_stage_config(stage);
result = simulate_link(cfg);
end
