extends Control
## Screen layout, panels, pop-ups and saving.

const TABS := ["rig", "machines", "workshop", "museum", "more"]
const LANGUAGES := {"en": "English", "ta": "தமிழ்"}

var game: DeepEarthGame
var save := BTSave.new("user://deep_earth.json", DeepEarthGame.SAVE_VERSION)
var world: World
var tab := "rig"
var amount := 1
var _hud := Control.new()
var _coins: Label
var _rate: Label
var _crystals: Label
var _crystal_box: Control
var _layer: Label
var _depth: Label
var _hot: PanelContainer
var _hot_label: Label
var _mission: Button
var _mission_label: Label
var _mission_bar: ProgressBar
var _mission_coin: Control
var _mission_reward: Label
var _blast: Button
var _map := Control.new()
var _sheet := PanelContainer.new()
var _list: VBoxContainer
var _scroll: ScrollContainer
var _tab_buttons := {}
var _badges := {}
var _live: Array[Callable] = []
var _overlay: Control
var _queue: Array[Callable] = []
var _ui_wait := 0.0
var _save_wait := 10.0
var _wall := 0.0
var _shown_coins := 0.0
var _heading: Font
var _save_enabled := true
const SPEEDS := [1, 2, 4]
const READ_WAIT := 14.0
var air: BTLively
var auto := true
var speed := 1
var _auto_wait := 1.0
var _claim_wait := 0.0
var _auto_button: Button
var _speed_button: Button

func _ready() -> void:
	game = DeepEarthGame.new()
	_save_enabled = DisplayServer.get_name() != "headless" and not OS.has_environment("DEEP_EARTH_GALLERY")
	var data := save.read() if _save_enabled else {}
	if not data.is_empty():
		game.from_dict(data)
		var shell: Dictionary = data.get("shell", {})
		auto = bool(shell.get("auto", true))
		speed = int(shell.get("speed", 1)) if int(shell.get("speed", 1)) in SPEEDS else 1
		Engine.time_scale = speed
	for s in ["dig", "break", "blast", "coin", "buy", "spark", "find", "layer", "cave"]:
		BT.audio.register(s, "res://audio/%s.wav" % s)
	_connect_game()
	_build()
	_wall = Time.get_unix_time_from_system()
	_came_back(BTOffline.elapsed(float(data.get("time", 0.0)), _wall, _offline_cap()))
	BT.settings.changed.connect(_setting_changed)
	resized.connect(_layout)
	get_tree().set_auto_accept_quit(false)
	get_tree().set_quit_on_go_back(false)

func _offline_cap() -> float:
	return float(game.cfg.offline_cap_hours) * 3600.0

func _connect_game() -> void:
	game.stratum_broken.connect(func(_i: int, coins: float, ore: String, n: int) -> void:
		if _busy_offline:
			return
		world.rock_broke(ore, n)
		world.float_text("+" + BTNumber.short(coins), Vector2(world.size.x * 0.5, world.face - 120.0), Palette.GOLD, 34)
		air.fly(Vector2(world.size.x * 0.5, world.face - 60.0), 4)
		BT.audio.play("break", randf_range(0.92, 1.08), 0.8)
		BT.haptics.pulse(18))
	game.find_made.connect(func(id: String) -> void: _queue.append(_show_find.bind(id)))
	game.layer_entered.connect(func(l: int) -> void:
		BT.analytics.event("layer", {"layer": l})
		_queue.append(_show_layer.bind(l)))
	game.centre_reached.connect(func() -> void: _queue.append(_show_centre))
	game.achievement.connect(func(id: String) -> void: _toast(BT.t("ach." + id)))

var _busy_offline := false

func _came_back(seconds: float) -> void:
	if seconds < 60.0:
		return
	_busy_offline = true
	var r := game.apply_offline(seconds)
	_busy_offline = false
	if r.strata > 0:
		_queue.push_front(_show_offline.bind(r))

# --- Building the screen ----------------------------------------------------

func _build() -> void:
	BTUI.clear(self)
	_live.clear()
	_overlay = null
	Palette.apply(BT.settings.get_value("high_contrast"))
	get_window().content_scale_factor = 1.14 if BT.settings.get_value("large_text") else 1.0
	var base: Font = load("res://assets/fonts/BalooThambi2.ttf")
	var body := BTUI.weight(base, 600)
	_heading = BTUI.weight(base, 800)
	theme = Theme.new()
	theme.default_font = body
	theme.default_font_size = 24
	world = World.new()
	world.game = game
	world.dug.connect(func(spark: bool) -> void:
		BT.audio.play("spark" if spark else "dig", randf_range(0.9, 1.12), 0.7)
		BT.haptics.pulse(20 if spark else 8))
	add_child(world)
	air = BTLively.new()
	air.coin = load("res://assets/ui/coin.webp")
	air.gift_art = load("res://assets/ui/crystal.webp")
	air.gifts = _save_enabled
	add_child(air)
	air.caught.connect(_caught)
	_hud = Control.new()
	_hud.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_hud)
	_build_hud()
	_sheet = PanelContainer.new()
	add_child(_sheet)
	_build_sheet()
	_layout()
	_open_tab(tab)
	_refresh()
	BT.audio.music("cave")

func _title(text: String, font_size: int, color: Color, wrap := false) -> Label:
	var l := BTUI.label(text, font_size, color, wrap)
	l.add_theme_font_override("font", _heading)
	return l

func _dark_box() -> StyleBoxFlat:
	return BTUI.box(Color(Palette.NIGHT, 0.82), 22, 12)

func _build_hud() -> void:
	var left := PanelContainer.new()
	left.name = "Money"
	left.add_theme_stylebox_override("panel", _dark_box())
	left.mouse_filter = MOUSE_FILTER_IGNORE
	_hud.add_child(left)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	left.add_child(row)
	row.add_child(BTUI.icon(load("res://assets/ui/coin.webp"), 58))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -10)
	row.add_child(col)
	_coins = _title("0", 38, Color.WHITE)
	col.add_child(_coins)
	_rate = BTUI.label("", 20, Color("e8cfae"))
	col.add_child(_rate)
	_crystal_box = HBoxContainer.new()
	row.add_child(_crystal_box)
	_crystal_box.add_child(BTUI.icon(load("res://assets/ui/crystal.webp"), 44))
	_crystals = _title("", 28, Color("9df3e6"))
	_crystal_box.add_child(_crystals)

	var right := PanelContainer.new()
	right.name = "Where"
	right.add_theme_stylebox_override("panel", _dark_box())
	right.mouse_filter = MOUSE_FILTER_IGNORE
	_hud.add_child(right)
	var rc := VBoxContainer.new()
	rc.add_theme_constant_override("separation", -8)
	right.add_child(rc)
	_depth = _title("", 32, Color.WHITE)
	_depth.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rc.add_child(_depth)
	_layer = BTUI.label("", 20, Color("e8cfae"))
	_layer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rc.add_child(_layer)

	_map = Control.new()
	_map.mouse_filter = MOUSE_FILTER_IGNORE
	_map.draw.connect(_draw_map)
	_hud.add_child(_map)

	_mission = Button.new()
	_mission.focus_mode = FOCUS_ALL
	_mission.pressed.connect(_claim)
	_hud.add_child(_mission)
	var mr := HBoxContainer.new()
	mr.set_anchors_preset(PRESET_FULL_RECT)
	mr.offset_left = 18
	mr.offset_right = -18
	mr.mouse_filter = MOUSE_FILTER_IGNORE
	mr.add_theme_constant_override("separation", 10)
	_mission.add_child(mr)
	var mc := VBoxContainer.new()
	mc.mouse_filter = MOUSE_FILTER_IGNORE
	mc.alignment = BoxContainer.ALIGNMENT_CENTER
	mc.size_flags_horizontal = SIZE_EXPAND_FILL
	mc.add_theme_constant_override("separation", 0)
	mr.add_child(mc)
	_mission_label = BTUI.label("", 22, Color.WHITE)
	_mission_label.clip_text = true
	_mission_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mc.add_child(_mission_label)
	_mission_bar = BTUI.bar(Palette.GOLD, Color(1, 1, 1, 0.22), 10)
	mc.add_child(_mission_bar)
	_mission_coin = BTUI.icon(load("res://assets/ui/coin.webp"), 36)
	_mission_coin.size_flags_vertical = SIZE_SHRINK_CENTER
	mr.add_child(_mission_coin)
	_mission_reward = _title("", 24, Palette.GOLD)
	mr.add_child(_mission_reward)

	_hot = PanelContainer.new()
	_hot.add_theme_stylebox_override("panel", BTUI.box(Color("a3200f"), 16, 10))
	_hot.mouse_filter = MOUSE_FILTER_IGNORE
	_hot_label = BTUI.label("", 21, Color.WHITE)
	_hot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hot.add_child(_hot_label)
	_hud.add_child(_hot)

	_blast = Button.new()
	_blast.icon = load("res://assets/ui/dynamite.webp")
	_blast.expand_icon = true
	_blast.tooltip_text = "B"
	_blast.size = Vector2(108, 108)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var b := BTUI.box(Color(Palette.NIGHT, 0.82), 54, 12, 5, Palette.GOLD)
		if st == "disabled":
			b.border_color = Color(1, 1, 1, 0.25)
		if st == "focus":
			b = BTUI.box(Color.TRANSPARENT, 58, 12, 4, Color("2f7de1"))
			b.set_expand_margin_all(4)
		_blast.add_theme_stylebox_override(st, b)
	_blast.add_theme_color_override("icon_disabled_color", Color(0.5, 0.5, 0.5, 0.6))
	_blast.pressed.connect(_use_dynamite)
	_blast.draw.connect(func() -> void:
		if game.dynamite_wait > 0.0:
			var part := 1.0 - game.dynamite_wait / float(game.cfg.dynamite_cooldown)
			_blast.draw_arc(_blast.size * 0.5, 51.0, -PI / 2, -PI / 2 + TAU * part, 48, Palette.GOLD, 6.0, true))
	_hud.add_child(_blast)

func _build_sheet() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	_sheet.add_child(v)
	_build_strip(v)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 14
	v.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = SIZE_EXPAND_FILL
	pad.mouse_filter = MOUSE_FILTER_PASS
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 16)
	_scroll.add_child(pad)
	_list = VBoxContainer.new()
	_list.mouse_filter = MOUSE_FILTER_PASS
	_list.add_theme_constant_override("separation", 12)
	pad.add_child(_list)
	var bar := PanelContainer.new()
	var bs := BTUI.box(Palette.card, 0, 6)
	bs.border_width_top = 2
	bs.border_color = Palette.line
	bar.add_theme_stylebox_override("panel", bs)
	v.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	bar.add_child(row)
	var icons := {"rig": "brand/splash.png", "machines": "machines/mole.webp", "workshop": "ores/gold.webp", "museum": "finds/ammonite.webp", "more": "ui/crystal.webp"}
	for id in TABS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 100)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.clip_text = true
		b.icon = load("res://assets/" + icons[id])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.text = BT.t("tab." + id)
		b.add_theme_font_size_override("font_size", 21)
		b.pressed.connect(_open_tab.bind(id))
		row.add_child(b)
		_tab_buttons[id] = b
		var dot := Panel.new()
		dot.add_theme_stylebox_override("panel", BTUI.box(Palette.ORANGE, 9, 0, 3, Palette.card))
		dot.size = Vector2(20, 20)
		dot.mouse_filter = MOUSE_FILTER_IGNORE
		dot.visible = false
		b.add_child(dot)
		b.resized.connect(func() -> void: dot.position = Vector2(b.size.x * 0.5 + 22, 6))
		_badges[id] = dot

func _build_strip(into: Control) -> void:
	var m := MarginContainer.new()
	for side in ["left", "right", "top"]:
		m.add_theme_constant_override("margin_" + side, 16)
	into.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	m.add_child(h)
	_auto_button = BTUI.button("", Palette.line, Palette.ink, 23)
	_speed_button = BTUI.button("", Palette.line, Palette.ink, 23)
	for b in [_auto_button, _speed_button]:
		b.custom_minimum_size.y = 62
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(b)
	_auto_button.pressed.connect(func() -> void:
		auto = not auto
		_paint_strip()
		_store())
	_speed_button.pressed.connect(func() -> void: set_speed(SPEEDS[(SPEEDS.find(speed) + 1) % SPEEDS.size()]))
	_paint_strip()

func set_speed(n: int) -> void:
	speed = n
	Engine.time_scale = n
	_paint_strip()
	_store()

func _paint_strip() -> void:
	for p in [[_auto_button, auto], [_speed_button, speed > 1]]:
		for st in ["normal", "hover", "pressed"]:
			p[0].add_theme_stylebox_override(st, BTUI.box(Palette.ORANGE if p[1] else Palette.line, 18, 8))
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			p[0].add_theme_color_override(c, Color.WHITE if p[1] else Palette.ink)
	_auto_button.text = BT.t("auto.on" if auto else "auto.off")
	_auto_button.accessibility_name = BT.t("auto.label") + ": " + _auto_button.text
	_speed_button.text = "%s  %d×" % [BT.t("speed.label"), speed]

## A crystal floats by now and then. Whoever catches it gets a minute of digging.
func _caught(at: Vector2) -> void:
	var v := game.stratum_value(mini(game.stratum, game.total_strata() - 1)) * 6.0
	game.wallet.add("coins", v)
	air.fly(at, 14)
	BT.audio.play("find")
	_toast(BT.t("gift.got", {"n": BTNumber.short(v)}))

func _input(event: InputEvent) -> void:
	if air and _overlay == null and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and air.touch(event.position):
		get_viewport().set_input_as_handled()

## The autopilot digs, blasts, builds and collects. Going back to the surface stays your decision.
func _auto_step() -> void:
	world.dig_with_key()
	if game.dynamite_wait <= 0.0 and not game.at_centre:
		_use_dynamite()
	if _mission.visible and game.missions.is_ready(game.stats):
		_claim_wait += 0.35 / speed
		if _claim_wait > 4.0:
			_claim_wait = 0.0
			_claim()
	for p in game.cfg.parts:
		if game.craft(p.id):
			BT.audio.play("buy")
			return
	var coins := game.wallet.get_amount("coins")
	var best := ""
	var cost := INF
	for levels in [game.upgrades, game.machines]:
		for id in levels.defs:
			if levels.is_maxed(id) or (levels == game.machines and not game.machine_unlocked(id)):
				continue
			if levels.next_cost(id) < cost:
				cost = levels.next_cost(id)
				best = id
	if best != "" and cost <= coins * 0.5:
		if game.machines.defs.has(best):
			game.buy_machine(best, 1)
		else:
			game.buy_upgrade(best, 1)

func _layout() -> void:
	if world == null:
		return
	var inset := 0.0
	var bottom := 0.0
	if OS.has_feature("mobile"):
		var k := size.y / maxf(get_window().size.y, 1.0)
		var safe := DisplayServer.get_display_safe_area()
		inset = safe.position.y * k
		bottom = maxf(get_window().size.y - safe.end.y, 0.0) * k
	var wide := size.x > size.y * 1.05
	var sheet_style := BTUI.box(Palette.paper, 0, 0)
	if wide:
		var pw := clampf(size.x * 0.34, 560.0, 720.0)
		world.position = Vector2.ZERO
		world.size = Vector2(size.x - pw, size.y)
		_sheet.position = Vector2(size.x - pw, 0)
		_sheet.size = Vector2(pw, size.y)
	else:
		var h := roundf(size.y * 0.57)
		world.position = Vector2.ZERO
		world.size = Vector2(size.x, h + 26)
		_sheet.position = Vector2(0, h)
		_sheet.size = Vector2(size.x, size.y - h)
		sheet_style.corner_radius_top_left = 28
		sheet_style.corner_radius_top_right = 28
	sheet_style.content_margin_bottom = bottom
	_sheet.add_theme_stylebox_override("panel", sheet_style)
	_hud.size = world.size
	air.position = world.position
	air.size = world.size
	air.purse = Vector2(50, 50 + inset)
	var money := _hud.get_node("Money") as Control
	var where := _hud.get_node("Where") as Control
	money.position = Vector2(14, 14 + inset)
	where.reset_size()
	where.position = Vector2(world.size.x - where.size.x - 14, 14 + inset)
	var mw := minf(world.size.x - 28, 560)
	_mission.size = Vector2(mw, 66)
	_mission.position = Vector2(14, 126 + inset)
	_hot.reset_size()
	_hot.position = Vector2((world.size.x - _hot.size.x) * 0.5, 202 + inset)
	_map.position = Vector2(world.size.x - 30, 206 + inset)
	_map.size = Vector2(16, world.size.y - 206 - inset - 180)
	_blast.position = Vector2(world.size.x - 126, world.size.y - 148)
	if _overlay:
		_overlay.size = size

## The whole Earth as one bar: each layer, and where the rig is.
func _draw_map() -> void:
	var n: int = game.cfg.layers.size()
	var h := _map.size.y / n
	_map.draw_rect(Rect2(-4, -4, _map.size.x + 8, _map.size.y + 8), Color(Palette.NIGHT, 0.8))
	for i in n:
		_map.draw_rect(Rect2(0, i * h + 1, _map.size.x, h - 2), Color(game.cfg.layers[i].tint).darkened(0.0 if i <= game.layer() else 0.6))
	var y := _map.size.y * (game.stratum + game.damage / game.max_hp()) / game.total_strata()
	_map.draw_colored_polygon(PackedVector2Array([Vector2(-20, y - 11), Vector2(-20, y + 11), Vector2(-2, y)]), Color.WHITE)

# --- Every frame ------------------------------------------------------------

func _process(delta: float) -> void:
	var now := Time.get_unix_time_from_system()
	var away := now - _wall
	_wall = now
	if away > 30.0:
		_came_back(minf(away, _offline_cap()))
	elif _overlay == null:
		game.tick(minf(delta, 0.25))
		if auto:
			_auto_wait -= delta
			if _auto_wait <= 0.0:
				_auto_wait = 0.35
				_auto_step()
	_ui_wait -= delta
	if _ui_wait <= 0.0:
		_ui_wait = 0.1
		air.kind = "motes" if game.layer() < 2 else "sparks"
		air.color = Color(game.cfg.layers[game.layer()].tint).lerp(Color.WHITE, 0.35)
		air.rays = 0.0
		_refresh()
	_shown_coins = lerpf(_shown_coins, game.wallet.get_amount("coins"), 1.0 - exp(-delta * 12.0))
	_coins.text = BTNumber.short(maxf(_shown_coins, 0.0))
	_map.queue_redraw()
	_blast.queue_redraw()
	if _overlay == null and not _queue.is_empty():
		(_queue.pop_front() as Callable).call()
	_save_wait -= delta
	if _save_wait <= 0.0:
		_store()

func _refresh() -> void:
	_rate.text = BT.t("ui.per_sec", {"n": BTNumber.short(game.drill_rate())})
	var crystals := game.wallet.get_amount("crystals")
	_crystal_box.visible = crystals > 0
	_crystals.text = BTNumber.short(crystals)
	_depth.text = _km(game.depth_km()) + "  " + str(int(game.temperature())) + "°C"
	_layer.text = BT.t("hud.centre") if game.at_centre else BT.t("layer." + game.cfg.layers[game.layer()].id)
	var where := _hud.get_node("Where") as Control
	where.reset_size()
	where.position.x = world.size.x - where.size.x - 14
	var m := game.missions.current()
	var ready := game.missions.is_ready(game.stats)
	_mission_label.text = BT.t("ui.all_missions") if m.is_empty() else (BT.t("ui.claim") + " · " if ready else "") + BT.t("mission." + m.id)
	_mission_bar.value = game.missions.progress(game.stats)
	_mission_bar.visible = not m.is_empty() and not ready
	_mission_coin.visible = not m.is_empty()
	_mission_reward.text = "" if m.is_empty() else "+" + BTNumber.short(game.mission_reward())
	_mission.disabled = not ready
	var ms := BTUI.box(Palette.GREEN if ready else Color(Palette.NIGHT, 0.82), 22, 8, 3 if ready else 0, Palette.GOLD)
	for st in ["normal", "hover", "pressed", "disabled"]:
		_mission.add_theme_stylebox_override(st, ms)
	var hf := game.heat_factor()
	_hot.visible = hf < 1.0 and not game.at_centre
	if _hot.visible:
		_hot_label.text = BT.t("hud.hot", {"n": int(hf * 100)})
		_hot.reset_size()
		_hot.position.x = (world.size.x - _hot.size.x) * 0.5
	_blast.disabled = game.dynamite_wait > 0.0 or game.at_centre
	for c in _live:
		c.call()
	_badges.rig.visible = tab != "rig" and game.cfg.upgrades.any(func(u: Dictionary) -> bool: return not game.upgrades.is_maxed(u.id) and game.wallet.get_amount("coins") >= game.upgrades.next_cost(u.id))
	_badges.machines.visible = tab != "machines" and game.cfg.machines.any(func(u: Dictionary) -> bool: return game.machine_unlocked(u.id) and game.wallet.get_amount("coins") >= game.machines.next_cost(u.id))
	_badges.workshop.visible = tab != "workshop" and game.cfg.parts.any(func(p: Dictionary) -> bool: return game.parts.can_craft(p.id, game.ores))

func _km(km: float) -> String:
	if km <= 0.0:
		return "0 m"
	if km < 1.0:
		return "%.1f m" % (km * 1000.0) if km < 0.1 else "%d m" % int(km * 1000.0)
	return "%.1f km" % km if km < 100.0 else "%s km" % _thousands(int(km))

func _thousands(n: int) -> String:
	return str(n) if n < 1000 else "%d,%03d" % [n / 1000, n % 1000]

# --- Tabs -------------------------------------------------------------------

func _open_tab(id: String) -> void:
	var same := tab == id
	tab = id
	for t in TABS:
		var on: bool = t == id
		var b: Button = _tab_buttons[t]
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, BTUI.box(Palette.line if on else Color.TRANSPARENT, 18, 6))
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, Palette.ink if on else Palette.soft)
	BTUI.clear(_list)
	_live.clear()
	match id:
		"rig": _tab_rig()
		"machines": _tab_machines()
		"workshop": _tab_workshop()
		"museum": _tab_museum()
		"more": _tab_more()
	if not same:
		_scroll.scroll_vertical = 0
	_ui_wait = 0.0

func _card() -> HBoxContainer:
	var p := PanelContainer.new()
	p.mouse_filter = MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", BTUI.box(Palette.card, 20, 12, 2, Palette.line))
	_list.add_child(p)
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_PASS
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	return h

func _words(h: HBoxContainer, title: String) -> Array:
	var v := VBoxContainer.new()
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.size_flags_vertical = SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", -4)
	h.add_child(v)
	var t := _title(title, 26, Palette.ink, true)
	v.add_child(t)
	var s := BTUI.label("", 22, Palette.soft, true)
	v.add_child(s)
	return [t, s]

func _price_button(h: HBoxContainer) -> Button:
	var b := BTUI.button("", Palette.ORANGE, Color.WHITE, 24)
	b.custom_minimum_size = Vector2(168, 78)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.icon = load("res://assets/ui/coin.webp")
	b.add_theme_constant_override("icon_max_width", 34)
	b.add_theme_color_override("font_disabled_color", Palette.soft)
	h.add_child(b)
	return b

func _amount_row() -> void:
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_PASS
	h.alignment = BoxContainer.ALIGNMENT_END
	_list.add_child(h)
	for a in [1, 10, 0]:
		var b := Button.new()
		b.text = "Max" if a == 0 else "×%d" % a
		b.mouse_filter = MOUSE_FILTER_PASS
		b.custom_minimum_size = Vector2(92, 56)
		b.add_theme_font_size_override("font_size", 22)
		var on: bool = amount == a
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, BTUI.box(Palette.ink if on else Palette.card, 28, 8, 2, Palette.ink if on else Palette.line))
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, Color.WHITE if on else Palette.ink)
		b.pressed.connect(func() -> void:
			amount = a
			_open_tab(tab))
		h.add_child(b)

func _count_for(levels: BTLevels, id: String) -> int:
	var d: Dictionary = levels.defs[id]
	var left := 1000
	if int(d.get("max_level", 0)) > 0:
		left = int(d.max_level) - levels.level(id)
	if amount > 0:
		return clampi(amount, 1, maxi(left, 1))
	return clampi(BTEconomy.affordable(d.base_cost, d.growth, levels.level(id), game.wallet.get_amount("coins"), left), 1, maxi(left, 1))

func _tab_rig() -> void:
	_amount_row()
	var icons := {"pick": "ores/flint.webp", "drill": "ui/drill.webp", "cart": "ui/coin.webp", "scanner": "machines/thumper.webp", "cooling": "ores/wadsleyite.webp"}
	for u in game.cfg.upgrades:
		var id: String = u.id
		var h := _card()
		h.add_child(BTUI.icon(load("res://assets/" + icons[id]), 76))
		var w := _words(h, BT.t("up." + id))
		var b := _price_button(h)
		b.pressed.connect(func() -> void:
			if game.buy_upgrade(id, _count_for(game.upgrades, id)):
				_bought(b))
		_live.append(func() -> void:
			var n := ""
			match id:
				"pick": n = BTNumber.short(game.tap_damage())
				"drill": n = BTNumber.short(3.0 * game._level_power(game.upgrades.level("drill")))
				"cart": n = str(15 * game.upgrades.level("cart"))
			w[0].text = "%s · %s" % [BT.t("up." + id), BT.t("ui.level", {"n": game.upgrades.level(id)})]
			w[1].text = BT.t("up." + id + ".info", {"n": n})
			_price(b, game.upgrades, id))

func _price(b: Button, levels: BTLevels, id: String) -> void:
	if levels.is_maxed(id):
		b.text = BT.t("ui.max")
		b.icon = null
		b.disabled = true
		return
	var n := _count_for(levels, id)
	var cost := levels.next_cost(id, n)
	b.text = BTNumber.short(cost) + ("" if n == 1 else "  ×%d" % n)
	b.disabled = game.wallet.get_amount("coins") < cost

func _tab_machines() -> void:
	_amount_row()
	for m in game.cfg.machines:
		var id: String = m.id
		var h := _card()
		var ic := BTUI.icon(load("res://assets/machines/%s.webp" % id), 88)
		h.add_child(ic)
		var w := _words(h, BT.t("machine." + id))
		var b := _price_button(h)
		b.pressed.connect(func() -> void:
			if game.buy_machine(id, _count_for(game.machines, id)):
				_bought(b))
		_live.append(func() -> void:
			var open := game.machine_unlocked(id)
			ic.modulate = Color.WHITE if open else Color(0, 0, 0, 0.35)
			var owned := game.machines.level(id)
			w[0].text = "%s · %d" % [BT.t("machine." + id), owned] if owned > 0 else BT.t("machine." + id)
			var next := BTEconomy.next_milestone(owned)
			var rate := BTNumber.short(BTAutomation.machine_rate(m, maxi(owned, 1)) * game.global_bonus())
			w[1].text = BT.t("ui.locked") if not open else BT.t("machine.info" if next > 0 else "machine.info_max", {"n": rate, "m": next})
			_price(b, game.machines, id)
			if not open:
				b.disabled = true)

func _tab_workshop() -> void:
	_list.add_child(BTUI.label(BT.t("workshop.intro"), 21, Palette.soft, true))
	for p in game.cfg.parts:
		var id: String = p.id
		var h := _card()
		h.add_child(BTUI.icon(load("res://assets/ores/%s.webp" % p.icon), 76))
		var w := _words(h, BT.t("part." + id))
		w[1].text = BT.t("part." + id + ".info")
		var need := HBoxContainer.new()
		need.mouse_filter = MOUSE_FILTER_IGNORE
		need.add_theme_constant_override("separation", 6)
		w[1].get_parent().add_child(need)
		var counts := {}
		for ore in p.items:
			need.add_child(BTUI.icon(load("res://assets/ores/%s.webp" % ore), 34))
			var l := BTUI.label("", 20, Palette.ink)
			need.add_child(l)
			counts[ore] = l
		var b := BTUI.button(BT.t("ui.make"), Palette.BLUE, Color.WHITE, 24)
		b.custom_minimum_size = Vector2(150, 78)
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		b.add_theme_color_override("font_disabled_color", Palette.soft)
		b.pressed.connect(func() -> void:
			if game.craft(id):
				_bought(b))
		h.add_child(b)
		_live.append(func() -> void:
			var made := game.parts.is_made(id)
			need.visible = not made
			b.text = BT.t("ui.done") if made else BT.t("ui.make")
			b.disabled = not game.parts.can_craft(id, game.ores)
			for ore in counts:
				var have := game.ores.count(ore)
				counts[ore].text = "%d/%d" % [mini(have, int(p.items[ore])), int(p.items[ore])]
				counts[ore].add_theme_color_override("font_color", Palette.GREEN if have >= int(p.items[ore]) else Palette.ORANGE))

func _tab_museum() -> void:
	_list.add_child(_title(BT.t("museum.count", {"n": game.finds.size(), "m": game.cfg.finds.size()}), 28, Palette.ink))
	_list.add_child(BTUI.label(BT.t("museum.bonus"), 21, Palette.soft, true))
	var g := GridContainer.new()
	g.columns = 4
	g.mouse_filter = MOUSE_FILTER_PASS
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	_list.add_child(g)
	for f in game.cfg.finds:
		var id: String = f.id
		var have := game.finds.has(id)
		var b := Button.new()
		b.mouse_filter = MOUSE_FILTER_PASS
		b.custom_minimum_size = Vector2(0, 148)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.icon = load("res://assets/finds/%s.webp" % id)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = BT.t("find." + id) if have else BT.t("museum.unknown")
		for st in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(st, BTUI.box(Palette.card if have else Color(Palette.line, 0.5), 20, 10, 2, Palette.line))
		b.add_theme_color_override("icon_disabled_color", Color(0.2, 0.13, 0.1, 0.28))
		b.disabled = not have
		b.pressed.connect(_show_find.bind(id))
		g.add_child(b)

func _tab_more() -> void:
	var h := _card()
	h.add_child(BTUI.icon(load("res://assets/ui/crystal.webp"), 84))
	var w := _words(h, BT.t("return.title"))
	var b := BTUI.button("", Palette.GREEN, Color.WHITE, 22)
	b.custom_minimum_size = Vector2(190, 78)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.pressed.connect(_ask_return)
	h.add_child(b)
	_live.append(func() -> void:
		var n := game.crystals_on_return()
		var own := game.wallet.get_amount("crystals")
		w[1].text = BT.t("return.locked") if n <= 0 else (BT.t("return.owned", {"n": BTNumber.short(own), "p": _percent(own)}) if own > 0 else BT.t("return.info", {"n": n, "p": _percent(1)}))
		b.visible = n > 0
		b.text = BT.t("return.button", {"n": n}))

	_list.add_child(_title("%s  %d/%d" % [BT.t("more.achievements"), game.achievements.count(), game.cfg.achievements.size()], 26, Palette.ink))
	var flow := HFlowContainer.new()
	flow.mouse_filter = MOUSE_FILTER_PASS
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	_list.add_child(flow)
	for a in game.cfg.achievements:
		var got := game.achievements.done.has(a.id)
		var p := PanelContainer.new()
		p.mouse_filter = MOUSE_FILTER_PASS
		p.add_theme_stylebox_override("panel", BTUI.box(Palette.GREEN if got else Color(Palette.line, 0.6), 22, 12))
		p.add_child(BTUI.label(BT.t("ach." + a.id), 20, Color.WHITE if got else Palette.soft))
		flow.add_child(p)

	_list.add_child(_title(BT.t("more.settings"), 26, Palette.ink))
	_option(BT.t("set.language"), LANGUAGES[BT.locale.code], func() -> void:
		var codes := LANGUAGES.keys()
		var next: String = codes[(codes.find(BT.locale.code) + 1) % codes.size()]
		BT.locale.setup(next)
		BT.settings.set_value("language", next))
	for key in ["sound", "music"]:
		_option(BT.t("set." + key), "%d%%" % roundi(float(BT.settings.get_value(key)) * 100), func() -> void:
			var v := float(BT.settings.get_value(key)) + 0.25
			BT.settings.set_value(key, 0.0 if v > 1.01 else minf(snappedf(v, 0.25), 1.0))
			BT.audio.play("coin"))
	for key in ["haptics", "hold_to_dig", "reduced_motion", "high_contrast", "large_text"]:
		_option(BT.t("set." + key), BT.t("set.on") if BT.settings.get_value(key) else BT.t("set.off"), func() -> void:
			BT.settings.set_value(key, not BT.settings.get_value(key)))
	var r := BTUI.button(BT.t("more.reset"), Palette.card, Color("a3200f"), 22)
	r.pressed.connect(_ask_reset)
	_list.add_child(r)
	_list.add_child(BTUI.label(BT.t("more.version", {"v": ProjectSettings.get_setting("application/config/version")}), 18, Palette.soft, true))

func _percent(crystals: float) -> String:
	return BTNumber.short(roundf(crystals * float(game.cfg.crystal_power) * 100.0))

func _option(name_text: String, value: String, action: Callable) -> void:
	var h := _card()
	var l := BTUI.label(name_text, 24, Palette.ink, true)
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(l)
	var b := BTUI.button(value, Palette.line, Palette.ink, 22)
	b.custom_minimum_size = Vector2(150, 64)
	b.accessibility_name = name_text + ": " + value
	b.pressed.connect(action)
	h.add_child(b)

func _bought(b: Control) -> void:
	BT.audio.play("buy", randf_range(0.97, 1.05))
	BT.haptics.pulse(12)
	_refresh()
	if BT.motion():
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE * 1.07, 0.06)
		tw.tween_property(b, "scale", Vector2.ONE, 0.12)

func _claim() -> void:
	if game.claim_mission() > 0.0:
		BT.audio.play("coin")
		BT.haptics.pulse(20)
		_refresh()

func _use_dynamite() -> void:
	if game.blast():
		world.explode()
		BT.audio.play("blast")
		BT.haptics.pulse(60)
		_refresh()

func _setting_changed(key: String) -> void:
	if key in ["language", "high_contrast", "large_text"]:
		_build.call_deferred()
	elif tab == "more":
		_open_tab.call_deferred("more")

# --- Pop-ups ----------------------------------------------------------------

func _popup(art: Texture2D, small: String, title: String, text: String, buttons: Array) -> void:
	world.stop_holding()
	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(Palette.NIGHT, 0.72)
	_overlay.size = size
	add_child(_overlay)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(PRESET_FULL_RECT)
	_overlay.add_child(mid)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = minf(size.x - 60, 560)
	p.add_theme_stylebox_override("panel", BTUI.box(Palette.card, 34, 30))
	mid.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var ic := BTUI.icon(art, 250)
	v.add_child(ic)
	if small != "":
		var s := BTUI.label(small, 22, Palette.ORANGE)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(s)
	var t := _title(title, 38, Palette.ink, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var l := BTUI.label(text, 25, Palette.soft, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var first: Button = null
	for b in buttons:
		var btn := BTUI.button(b[0], b[1], b[2], 26)
		btn.pressed.connect(func() -> void:
			_close_popup()
			if b[3].is_valid():
				b[3].call())
		v.add_child(btn)
		if first == null:
			first = btn
	first.grab_focus.call_deferred()
	# With the autopilot on, a pop-up that only says something closes by itself.
	if auto and buttons.size() == 1:
		var mine := _overlay
		var wait := p.create_tween().set_ignore_time_scale()
		wait.tween_interval(READ_WAIT)
		wait.tween_callback(func() -> void:
			if mine == _overlay and auto:
				first.pressed.emit())
	if BT.motion():
		p.scale = Vector2.ONE * 0.9
		p.modulate.a = 0.0
		p.resized.connect(func() -> void: p.pivot_offset = p.size * 0.5)
		var tw := p.create_tween().set_parallel()
		tw.tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "modulate:a", 1.0, 0.15)

func _close_popup() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null

func _ok(text: String) -> Array:
	return [[text, Palette.ORANGE, Color.WHITE, Callable()]]

func _show_find(id: String) -> void:
	BT.audio.play("find")
	_popup(load("res://assets/finds/%s.webp" % id), BT.t("ui.nice"), BT.t("find." + id), BT.t("find." + id + ".fact"), _ok(BT.t("ui.continue")))
	if tab == "museum":
		_open_tab("museum")

func _show_layer(l: int) -> void:
	BT.audio.play("layer")
	var d: Dictionary = game.cfg.layers[l]
	_popup(load("res://assets/layers/%s.webp" % d.id), "%s · %s" % [BT.t("hud.new_layer"), _km(d.top_km)], BT.t("layer." + d.id), BT.t("layer." + d.id + ".fact"), _ok(BT.t("ui.continue")))

func _show_offline(r: Dictionary) -> void:
	_popup(load("res://assets/brand/splash.png"), "", BT.t("offline.title"), BT.t("offline.info", {"t": BTNumber.duration(r.seconds), "s": r.strata}) + "\n" + BT.t("offline.coins", {"n": BTNumber.short(r.coins)}), _ok(BT.t("ui.continue")))

func _show_centre() -> void:
	BT.audio.play("layer")
	_popup(load("res://assets/finds/heart.webp"), "", BT.t("centre.title"), BT.t("centre.info"), [[BT.t("return.button", {"n": game.crystals_on_return()}), Palette.GREEN, Color.WHITE, _return_now], [BT.t("ui.cancel"), Palette.line, Palette.ink, Callable()]])

func _ask_return() -> void:
	var n := game.crystals_on_return()
	_popup(load("res://assets/ui/crystal.webp"), "", BT.t("return.title"), BT.t("return.info", {"n": n, "p": _percent(1)}), [[BT.t("return.button", {"n": n}), Palette.GREEN, Color.WHITE, _return_now], [BT.t("ui.cancel"), Palette.line, Palette.ink, Callable()]])

func _return_now() -> void:
	game.return_to_surface()
	_store()
	_open_tab("rig")

func _ask_reset() -> void:
	_popup(load("res://assets/brand/splash.png"), "", BT.t("more.reset"), BT.t("reset.info"), [[BT.t("ui.cancel"), Palette.line, Palette.ink, Callable()], [BT.t("reset.yes"), Color("a3200f"), Color.WHITE, func() -> void:
		save.erase()
		_queue.clear()
		game = DeepEarthGame.new()
		_shown_coins = 0.0
		tab = "rig"
		_connect_game()
		_build()]])

func _toast(text: String) -> void:
	if world == null or _busy_offline:
		return
	var p := PanelContainer.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", BTUI.box(Palette.GREEN, 24, 14))
	var h := HBoxContainer.new()
	h.add_child(BTUI.icon(load("res://assets/ui/coin.webp"), 34))
	h.add_child(BTUI.label(text, 23, Color.WHITE))
	p.add_child(h)
	_hud.add_child(p)
	p.reset_size()
	p.position = Vector2((world.size.x - p.size.x) * 0.5, 250)
	var tw := p.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)

# --- Keys and lifecycle -----------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key := (event as InputEventKey).keycode
	if key == KEY_ESCAPE:
		_close_popup()
	elif _overlay:
		return
	elif key == KEY_SPACE:
		world.dig_with_key()
	elif key == KEY_B:
		_use_dynamite()
	elif key == KEY_A:
		_auto_button.pressed.emit()
	elif key == KEY_S:
		_speed_button.pressed.emit()
	elif key >= KEY_1 and key <= KEY_5:
		_open_tab(TABS[key - KEY_1])

func _store() -> void:
	_save_wait = 10.0
	var data := game.to_dict()
	data["shell"] = {"auto": auto, "speed": speed}
	if _save_enabled and not save.write(data):
		push_warning("Could not save: " + save.last_error)

func _notification(what: int) -> void:
	if game == null:
		return
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			_store()
			get_tree().quit()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if _overlay:
				_close_popup()
			else:
				_store()
				get_tree().quit()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if world:
				world.stop_holding()
			_store()
