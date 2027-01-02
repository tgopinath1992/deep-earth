extends Node
## Real gameplay pictures for the website and stores. Needs a window:
## DEEP_EARTH_GALLERY=out_folder godot --path . res://tests/store_shots.tscn
var main: Control

func _ready() -> void:
	var out := OS.get_environment("DEEP_EARTH_GALLERY")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for s in [["desktop", Vector2i(1600, 1000)], ["phone", Vector2i(720, 1480)]]:
		DisplayServer.window_set_size(s[1])
		await setup(106, "machines", {"mole": 27, "hammer": 14, "laser": 6})
		await shot("%s/screen-%s.png" % [out, s[0]])
		await setup(163, "museum", {"mole": 60, "hammer": 41, "laser": 30, "thumper": 22, "plasma": 9})
		await shot("%s/screen-%s-2.png" % [out, s[0]])
		await setup(0, "rig", {"mole": 1})
		await shot("%s/screen-%s-3.png" % [out, s[0]])
		await setup(58, "machines", {"mole": 12, "hammer": 4})
		await shot("%s/screen-%s-4.png" % [out, s[0]])
	get_tree().quit()

func setup(stratum: int, tab: String, machines: Dictionary) -> void:
	var g: DeepEarthGame = main.game
	g.wallet.from_dict({"coins": 4.2e6 if stratum > 10 and stratum < 150 else (8.8e9 if stratum > 10 else 300.0), "crystals": 24})
	g.upgrades.from_dict({"pick": 31, "drill": 34, "cart": 18, "scanner": 5, "cooling": 15} if stratum > 10 else {"pick": 2})
	g.machines.from_dict(machines)
	g.missions.index = 13 if stratum < 150 else 16
	g.stats.values["deepest"] = stratum
	g.stratum = stratum
	g.damage = g.max_hp() * 0.6
	for f in g.cfg.finds:
		if int(f.layer) <= g.layer():
			g.finds[f.id] = true
	main._open_tab(tab)
	main.world.scroll = main.world._target()
	main.world.has_turned = true
	for i in 30:
		g.damage = minf(g.damage, g.max_hp() * 0.5)
		g.stratum = stratum
		await get_tree().process_frame

func shot(path: String) -> void:
	main._queue.clear()
	main._close_popup()
	for c in main._hud.get_children():
		if c is PanelContainer and not c.name in ["Money", "Where"] and c != main._hot:
			c.queue_free()
	await get_tree().create_timer(0.25).timeout
	main._queue.clear()
	main._close_popup()
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(path)
