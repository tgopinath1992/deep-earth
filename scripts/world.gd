class_name World
extends Control
## The view down the shaft: rock, rig, machines, cracks, sparks and flying ore.

signal dug(spark: bool)

const STEP := 118.0          # pixels per rock level
const RIG_SCALE := 0.5
const SPARK_RADIUS := 62.0

var game: DeepEarthGame
var scroll := -460.0
var face := 460.0
var _rock := ColorRect.new()
var _mat := ShaderMaterial.new()
var _sky := TextureRect.new()
var _behind := Node2D.new()
var _rig := Node2D.new()
var _cone := Sprite2D.new()
var _body := Sprite2D.new()
var _front := Node2D.new()
var _chips: Array[CPUParticles2D] = []
var _chip_i := 0
var _textures := {}
var _turn := 0.0
var _kick := 0.0
var _shake := 0.0
var _spark := Vector2.ZERO
var _spark_age := 0.0
var _spark_on := false
var _spark_wait := 1.0
var _holding := false
var _hold_pos := Vector2.ZERO
var _hold_wait := 0.0
var _floaters := 0
var _glow: Texture2D
var _time := 0.0

func _ready() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_STOP
	_glow = _make_glow()
	for l in game.cfg.layers:
		_textures[l.id] = load("res://assets/layers/%s.webp" % l.id)
		_textures[l.ore] = load("res://assets/ores/%s.webp" % l.ore)
	for m in game.cfg.machines:
		_textures[m.id] = load("res://assets/machines/%s.webp" % m.id)
	_sky.texture = load("res://assets/layers/surface.webp")
	_sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_sky.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_sky)
	_mat.shader = load("res://shaders/rock.gdshader")
	_rock.material = _mat
	_rock.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_rock)
	_behind.draw.connect(_draw_behind)
	add_child(_behind)
	_cone.texture = load("res://assets/rig/cone.webp")
	var dm := ShaderMaterial.new()
	dm.shader = load("res://shaders/drill.gdshader")
	_cone.material = dm
	_cone.centered = false
	_cone.scale = Vector2.ONE * RIG_SCALE
	_cone.position = Vector2(-_cone.texture.get_width() * 0.5 * RIG_SCALE, -_cone.texture.get_height() * RIG_SCALE)
	_rig.add_child(_cone)
	_body.texture = load("res://assets/rig/body.webp")
	_body.centered = false
	_body.scale = Vector2.ONE * RIG_SCALE
	# The cabin sheet was cut 0.555 of the way down the original picture.
	_body.position = Vector2(-_body.texture.get_width() * 0.5 * RIG_SCALE, _cone.position.y - 358.0 * RIG_SCALE + 2.0)
	_rig.add_child(_body)
	add_child(_rig)
	_front.draw.connect(_draw_front)
	add_child(_front)
	for i in 4:
		_chips.append(_make_chips())
	resized.connect(_layout)
	_layout()
	scroll = _target()

func _layout() -> void:
	face = clampf(size.y * 0.76, 380.0, size.y - 110.0)
	_rock.size = size
	_mat.set_shader_parameter("size", size)
	_mat.set_shader_parameter("face", face)
	_mat.set_shader_parameter("shaft", _shaft())
	scroll = _target()

func _shaft() -> float:
	return minf(150.0, size.x * 0.24)

func _target() -> float:
	return (game.stratum + 0.55 * clampf(game.damage / game.max_hp(), 0.0, 1.0)) * STEP - face

func _process(delta: float) -> void:
	_time += delta
	var rate := game.drill_rate()
	var goal := _target()
	if absf(goal - scroll) > STEP * 8.0:
		scroll = goal - signf(goal - scroll) * STEP * 8.0 if BT.motion() else goal
	scroll = lerpf(scroll, goal, 1.0 - exp(-delta * 7.0))
	_kick = move_toward(_kick, 0.0, delta * 60.0)
	_shake = move_toward(_shake, 0.0, delta * 26.0)
	var speed := 0.0 if game.at_centre else clampf(log(1.0 + rate) * 0.35, 0.0, 2.6) + _kick * 0.35
	_turn += delta * speed * (1.0 if BT.motion() else 0.35)
	(_cone.material as ShaderMaterial).set_shader_parameter("turn", _turn)
	var wobble := Vector2.ZERO
	if BT.motion():
		wobble = Vector2(sin(_time * 47.0), cos(_time * 53.0)) * minf(speed, 1.5) * 0.9
		wobble += Vector2(sin(_time * 90.0), cos(_time * 77.0)) * _shake
	_rig.position = Vector2(size.x * 0.5, face + 22.0 + _kick * 0.9) + wobble
	_update_rock()
	_update_spark(delta)
	if _holding and BT.settings.get_value("hold_to_dig"):
		_hold_wait -= delta
		if _hold_wait <= 0.0:
			_hold_wait = 0.2
			_hit(_hold_pos, false)
	_behind.queue_redraw()
	_front.queue_redraw()

func _update_rock() -> void:
	var span := STEP * game.per_layer()
	var l := clampi(int(maxf(scroll, 0.0) / span), 0, game.cfg.layers.size() - 1)
	var n := mini(l + 1, game.cfg.layers.size() - 1)
	_mat.set_shader_parameter("tex_a", _textures[game.cfg.layers[l].id])
	_mat.set_shader_parameter("tex_b", _textures[game.cfg.layers[n].id])
	_mat.set_shader_parameter("boundary", (l + 1) * span)
	_mat.set_shader_parameter("scroll", scroll)
	_mat.set_shader_parameter("tint", Color(game.cfg.layers[game.layer()].tint))
	_mat.set_shader_parameter("heat", clampf((game.layer() - 3) / 4.0, 0.0, 1.0))
	_mat.set_shader_parameter("motion", 1.0 if BT.motion() else 0.0)
	_sky.visible = scroll < 0.0
	if _sky.visible:
		var h := maxf(size.y * 0.9, size.x * 0.66)
		_sky.size = Vector2(size.x, h)
		_sky.position.y = -scroll - h + 14.0

# --- Input ------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_holding = event.pressed
		_hold_pos = event.position
		_hold_wait = 0.35
		if event.pressed:
			_hit(event.position, true)
	elif event is InputEventMouseMotion and _holding:
		_hold_pos = event.position

func stop_holding() -> void:
	_holding = false

func dig_with_key() -> void:
	_hit(_spark if _spark_on else Vector2(size.x * 0.5, face), true)

func _hit(at: Vector2, can_spark: bool) -> void:
	if game.at_centre:
		return
	var spark := can_spark and _spark_on and at.distance_to(_spark) < SPARK_RADIUS
	if spark:
		_spark_on = false
		_spark_wait = randf_range(0.9, 1.8)
	_kick = minf(_kick + (7.0 if spark else 4.0), 12.0)
	dug.emit(spark)
	var d := game.tap(spark)
	var p := _spark if spark else Vector2(size.x * 0.5 + randf_range(-60, 60), face + randf_range(-4, 24))
	chips(p, 14 if spark else 6)
	float_text(BTNumber.short(d), p + Vector2(0, -24), Palette.GOLD if spark else Color.WHITE, 46 if spark else 30)

func _update_spark(delta: float) -> void:
	if game.at_centre:
		_spark_on = false
		return
	if _spark_on:
		_spark_age += delta
		if _spark_age > 3.2:
			_spark_on = false
			_spark_wait = 0.8
	else:
		_spark_wait -= delta
		if _spark_wait <= 0.0:
			_spark_on = true
			_spark_age = 0.0
			var side := -1.0 if randf() < 0.5 else 1.0
			_spark = Vector2(size.x * 0.5 + side * randf_range(70.0, _shaft() + 20.0), face + randf_range(30.0, minf(74.0, size.y - face - 50.0)))

# --- Effects ----------------------------------------------------------------

func chips(at: Vector2, amount: int) -> void:
	var c := _chips[_chip_i]
	_chip_i = (_chip_i + 1) % _chips.size()
	c.position = at
	c.amount = maxi(amount if BT.motion() else 3, 1)
	c.color = Color(game.cfg.layers[game.layer()].tint).lerp(Color("6b4a38"), 0.45)
	c.restart()

func rock_broke(ore: String, count: int) -> void:
	_shake = 5.0 if BT.motion() else 0.0
	chips(Vector2(size.x * 0.5, face), 22)
	if _floaters > 24:
		return
	for i in mini(count, 3):
		var s := Sprite2D.new()
		s.texture = _textures[ore]
		s.scale = Vector2.ONE * 0.30
		s.position = Vector2(size.x * 0.5 + randf_range(-70, 70), face)
		add_child(s)
		_floaters += 1
		var out := s.position + Vector2(randf_range(-120, 120), randf_range(-130, -70))
		var tw := s.create_tween()
		tw.tween_property(s, "position", out, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "position", Vector2(54, 54), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(s, "scale", Vector2.ONE * 0.12, 0.45)
		tw.finished.connect(func() -> void:
			_floaters -= 1
			s.queue_free())

func explode() -> void:
	_shake = 16.0 if BT.motion() else 0.0
	for i in 3:
		chips(Vector2(size.x * 0.5 + (i - 1) * 90.0, face), 30)
	var s := Sprite2D.new()
	s.texture = _glow
	s.modulate = Color(1.0, 0.8, 0.4, 1.0)
	s.position = Vector2(size.x * 0.5, face)
	s.scale = Vector2.ONE
	add_child(s)
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "scale", Vector2.ONE * 7.0, 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.45)
	tw.chain().tween_callback(s.queue_free)

func float_text(text: String, at: Vector2, color: Color, font_size: int) -> void:
	if _floaters > 24:
		return
	var l := BTUI.label(text, font_size, color)
	l.add_theme_color_override("font_outline_color", Palette.NIGHT)
	l.add_theme_constant_override("outline_size", 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(200, 50)
	l.position = at - Vector2(100, 25)
	add_child(l)
	_floaters += 1
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - (80.0 if BT.motion() else 12.0), 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.4)
	tw.chain().tween_callback(func() -> void:
		_floaters -= 1
		l.queue_free())

func _make_chips() -> CPUParticles2D:
	var c := CPUParticles2D.new()
	c.emitting = false
	c.one_shot = true
	c.explosiveness = 0.95
	c.lifetime = 0.7
	c.direction = Vector2(0, -1)
	c.spread = 75.0
	c.gravity = Vector2(0, 1100)
	c.initial_velocity_min = 180.0
	c.initial_velocity_max = 460.0
	c.angular_velocity_min = -400.0
	c.angular_velocity_max = 400.0
	c.scale_amount_min = 4.0
	c.scale_amount_max = 13.0
	add_child(c)
	return c

func _make_glow() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 128
	t.height = 128
	return t

func _sprite(canvas: CanvasItem, tex: Texture2D, at: Vector2, px: float, color := Color.WHITE) -> void:
	canvas.draw_texture_rect(tex, Rect2(at - Vector2(px, px) * 0.5, Vector2(px, px)), false, color)

## Ore set in the walls, and the machines working in their alcoves.
func _draw_behind() -> void:
	var first := maxi(int(scroll / STEP), 0)
	var last := mini(int((scroll + size.y) / STEP) + 1, game.total_strata() - 1)
	var wall := _shaft() + 20.0
	for s in range(first, last + 1):
		var ore := str(game.cfg.layers[game.layer_of(s)].ore)
		for k in 2:
			var h := absi(hash(s * 7919 + k * 104729))
			var side := -1.0 if (h % 2 == 0) == (k == 0) else 1.0
			var room := size.x * 0.5 - wall - 70.0
			var x := size.x * 0.5 + side * (wall + 42.0 + float(h % 997) / 997.0 * maxf(room, 1.0))
			var y := (s + 0.5) * STEP - scroll + float(h % 41) - 20.0
			if y < -50.0 or y > size.y + 50.0 or (s + 0.5) * STEP < 40.0:
				continue
			var lit := 0.45 + 0.55 * exp(-Vector2(x - size.x * 0.5, y - face).length() / 260.0)
			_sprite(_behind, _textures[ore], Vector2(x, y), 46.0 + h % 22, Color(lit, lit, lit, 0.95))
	if BT.motion():
		_life()
	var i := 0
	for m in game.cfg.machines:
		if game.machines.level(m.id) > 0:
			var side := -1.0 if i % 2 == 0 else 1.0
			var at := Vector2(size.x * 0.5 + side * (_shaft() + 66.0), face - 66.0 - i * 62.0)
			if at.y + scroll > 30.0:
				_behind.draw_circle(at, 58.0, Color(0.06, 0.035, 0.03, 0.9), true, -1.0, true)
				var tint := Color(game.cfg.layers[game.layer()].tint)
				_behind.draw_arc(at, 58.0, 0, TAU, 40, Color(tint, 0.5), 3.0, true)
				var bob := sin(_time * 9.0 + i) * 2.5 if BT.motion() else 0.0
				# Each machine throws light and little stones while it works.
				if BT.motion():
					var turn := _time * (2.0 + 0.3 * i) * side
					for k in 3:
						_behind.draw_arc(at, 52.0, turn + k * TAU / 3.0, turn + k * TAU / 3.0 + 0.7, 10, Color(tint.lerp(Color.WHITE, 0.4), 0.85), 4.0, true)
					for k in 4:
						var u := fmod(_time * 0.9 + k * 0.25 + i * 0.13, 1.0)
						_behind.draw_circle(at + Vector2(-side * (50.0 + 42.0 * u), -28.0 * sin(u * PI) + 34.0 * u), 4.5 * (1.0 - u), Color(tint.lerp(Color.WHITE, 0.3), 1.0 - u))
				_sprite(_behind, _textures[m.id], at + Vector2(0, bob), 94.0 + (2.0 * sin(_time * 7.0 + i) if BT.motion() else 0.0))
		i += 1

## Water drips high up, gas and glowing bubbles rise further down.
func _life() -> void:
	var l := game.layer()
	var tint := Color(game.cfg.layers[l].tint)
	for k in 10:
		var x := size.x * (0.06 + 0.88 * fmod(k * 0.3819, 1.0))
		if absf(x - size.x * 0.5) < _shaft() + 12.0:
			continue
		var u := fmod(_time * (0.16 + 0.02 * (k % 4)) + k * 0.217, 1.0)
		if l < 2:
			_behind.draw_circle(Vector2(x, size.y * (0.25 + 0.7 * u * u)), 3.5, Color(0.6, 0.85, 1.0, 0.65 * (1.0 - u)))
		else:
			var p := Vector2(x + sin(u * 9.0 + k) * 16.0, size.y * (1.0 - 0.75 * u))
			_sprite(_behind, _glow, p, 50.0 * (1.0 - 0.4 * u), Color(tint.lerp(Color(1.0, 0.7, 0.3), 0.5), 0.5 * sin(u * PI)))
			_behind.draw_circle(p, 4.0 * (1.0 - u * 0.5), Color(1.0, 0.9, 0.6, 0.8 * sin(u * PI)))
	# The lamp of the rig sweeps over the rock.
	var at := Vector2(size.x * 0.5, face - 10.0)
	var turn := PI * 0.5 + 0.55 * sin(_time * 0.7)
	for s in [-1.0, 1.0]:
		var a: float = turn + s * 0.5
		_behind.draw_colored_polygon(PackedVector2Array([at, at + Vector2.from_angle(a - 0.16) * 330.0, at + Vector2.from_angle(a + 0.16) * 330.0]), Color(1.0, 0.93, 0.7, 0.07))

func _draw_front() -> void:
	if game.at_centre:
		var pulse := 1.0 + (0.06 * sin(_time * 2.0) if BT.motion() else 0.0)
		_sprite(_front, _glow, Vector2(size.x * 0.5, face + 40.0), 620.0 * pulse, Color(1.0, 0.9, 0.55, 0.55))
		return
	# Cracks grow from the drill tip as the rock weakens.
	var f := clampf(game.damage / game.max_hp(), 0.0, 1.0)
	var tip := Vector2(size.x * 0.5, face + 22.0)
	for i in 7:
		var h := absi(hash(game.stratum * 131 + i * 17))
		var a := PI * (0.06 + 0.88 * (i + float(h % 100) / 140.0) / 7.0)
		var reach := (46.0 + h % 90) * f
		if reach < 6.0:
			continue
		var pts := PackedVector2Array([tip])
		for k in 3:
			var bend := (float((h >> (k * 3)) % 100) / 100.0 - 0.5) * 0.7
			pts.append(pts[k] + Vector2(cos(a + bend), sin(a + bend)) * reach / 3.0)
		_front.draw_polyline(pts, Color(0.05, 0.02, 0.01, 0.85), 2.5 + 4.0 * f, true)
	if _spark_on:
		var fade := clampf(minf(_spark_age * 6.0, (3.2 - _spark_age) * 3.0), 0.0, 1.0)
		var pulse := 1.0 + (0.14 * sin(_time * 8.0) if BT.motion() else 0.0)
		_sprite(_front, _glow, _spark, 150.0 * pulse, Color(1.0, 0.85, 0.3, 0.75 * fade))
		_front.draw_arc(_spark, 34.0 * pulse, 0, TAU, 32, Color(1, 1, 1, fade), 5.0, true)
		var star := PackedVector2Array()
		for i in 8:
			var r := 22.0 if i % 2 == 0 else 8.0
			star.append(_spark + Vector2.from_angle(i * PI / 4.0 + (_time if BT.motion() else 0.0)) * r)
		_front.draw_colored_polygon(star, Color(1.0, 0.97, 0.75, fade))
