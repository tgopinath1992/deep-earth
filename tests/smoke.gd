extends Node
## Opens the real game without a screen and uses every tab and pop-up.
func _ready() -> void:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	for i in 40:
		main.world.dig_with_key()
		await get_tree().process_frame
	var ok: bool = main.game.stratum > 0
	main.game.wallet.add("coins", 1e6)
	for t in main.TABS:
		main._open_tab(t)
		main._refresh()
		await get_tree().process_frame
	main._use_dynamite()
	main._ask_return()
	await get_tree().process_frame
	main._close_popup()
	for f in main.game.cfg.finds:
		main._show_find(f.id)
		main._close_popup()
	BT.settings.set_value("high_contrast", true)
	BT.settings.set_value("large_text", true)
	await get_tree().process_frame
	await get_tree().process_frame
	ok = ok and main._list.get_child_count() > 0
	print("SMOKE ", "ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
