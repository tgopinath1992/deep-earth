extends Node
## Saves pictures of the main states. Run with a window:
## DEEP_EARTH_GALLERY=out_folder godot --path . res://tests/gallery.tscn
var main: Control

func _ready() -> void:
	var out := OS.get_environment("DEEP_EARTH_GALLERY")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await shot(out, "01_start")
	main.game.wallet.add("coins", 900)
	main.game.buy_upgrade("drill", 6)
	main.game.buy_machine("mole", 2)
	main.game.stratum = 12
	main.game.damage = main.game.max_hp() * 0.7
	await shot(out, "02_soil")
	main.game.wallet.add("coins", 1e9)
	for m in main.game.cfg.machines:
		main.game.buy_machine(m.id, 3)
	main.game.stratum = 49
	main._open_tab("machines")
	await shot(out, "03_machines")
	main.game.stratum = 101
	main.game.ores.add("gold", 20)
	main.game.ores.add("coal", 12)
	main._open_tab("workshop")
	await shot(out, "04_workshop")
	main.game.stratum = 152
	for i in 11:
		main.game.finds[main.game.cfg.finds[i].id] = true
	main._open_tab("museum")
	await shot(out, "05_museum")
	main._show_find("trilobite")
	await shot(out, "06_find")
	main._close_popup()
	main.game.stratum = 190
	main.game.wallet.add("crystals", 40)
	main._open_tab("more")
	await shot(out, "07_more")
	BT.settings.persist = false
	BT.locale.setup("ta")
	main._build()
	main._open_tab("rig")
	main.game.upgrades.levels["cooling"] = 15
	await shot(out, "08_tamil")
	BT.locale.setup("en")
	main._build()
	DisplayServer.window_set_size(Vector2i(1280, 720))
	main.game.stratum = 110
	await shot(out, "09_wide")
	get_tree().quit()

func shot(out: String, shot_name: String) -> void:
	await get_tree().create_timer(0.3).timeout
	main._queue.clear()
	if not shot_name.contains("find"):
		main._close_popup()
	await get_tree().create_timer(1.1).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot_name])
