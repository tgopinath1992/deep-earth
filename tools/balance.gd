extends SceneTree
## Try other numbers: godot --headless --path . -s tools/balance.gd -- hp_growth=1.14 value_growth=1.13
func _initialize() -> void:
	var g := DeepEarthGame.new()
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		g.cfg[kv[0]] = float(kv[1])
	g.rng.seed = 11
	var play: GDScript = load("res://tests/test_pacing.gd")
	var r: Dictionary = play.play(g, 5 * 3600.0)
	var mins := []
	for l in r.marks:
		mins.append(snappedf(r.marks[l] / 60.0, 0.1))
	var n := g.return_to_surface()
	var s := g.stratum
	var r2: Dictionary = play.play(g, 5 * 3600.0)
	print(OS.get_cmdline_user_args(), " layers(min) ", mins, " end ", BTNumber.duration(r.time), " wait ", r.longest_wait, " crystals ", n, " dive2 ", BTNumber.duration(r2.time))
	quit()
