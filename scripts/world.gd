class_name World
extends BTStage3D
## The Earth in 3D, cut open like a cake: the rig drills in its shaft, the rock above stands
## behind it and the layers to come show below. The player can turn all of it.

signal dug(spark: bool)

const STEP := 1.2            # height of one rock level
const WIDE := 4.2            # radius of the shaft
const ROUND := 14            # pieces of rock in one ring
const SPARK_RADIUS := 70.0
const ROCK := ["8f6038", "cfa468", "b08c88", "64903e", "3470b8", "8a3a2a", "944a1e", "c8b070"]
const AIR := ["3a2a22", "4a3a2a", "3a2c34", "1e2c1a", "101e38", "2e100c", "4a1c0a", "6a4a1a"]

var game: DeepEarthGame
## How many levels the rig has gone down.
var scroll := 0.0
var _lamp := OmniLight3D.new()
var _loot: Array = []
var _turn := 0.0
var _kick := 0.0
var _shake := 0.0
var _flash := 0.0
var _spark := Vector3.ZERO
var _spark_age := 0.0
var _spark_on := false
var _spark_wait := 1.0
var _again := 0.0
var _mood := -1
var _rig_yaw := 0.3

func _ready() -> void:
	super()
	clip_contents = true
	models("res://assets/models.bin")
	yaw = 0.45
	pitch = 0.5
	idle_turn = 0.05
	fit = Vector2(10.6, 12.2)
	target = Vector3(0, 1.2, 0)
	turn_hint_at = 0.86
	_lamp.light_color = Color("fff0c8")
	_lamp.omni_range = 8.0
	view.add_child(_lamp)
	scroll = _target()
	_aim(0.0)

func _target() -> float:
	return game.stratum + 0.55 * clampf(game.damage / game.max_hp(), 0.0, 1.0)

## Each layer has its own light: day above, glowing heat below.
func _light_up() -> void:
	var l := game.layer()
	var key := l if scroll > 9.0 else 100 + int(scroll)
	if key == _mood:
		return
	_mood = key
	var day := clampf(1.0 - scroll / 9.0, 0.0, 1.0)
	var deep := Color(AIR[l])
	air(deep.darkened(0.3).lerp(Color("3f94e0"), day), deep.lightened(0.14).lerp(Color("cfeaff"), day), deep.darkened(0.4).lerp(Color("6a4a34"), day), 0.7 * day)
	var hot := clampf((l - 3) / 4.0, 0.0, 1.0)
	light(Vector3(-52, 30, 0), Color("fff0d0").lerp(Color("ffb878"), hot), 0.62 + 0.12 * day, Color("bccbe8").lerp(Color("ffb08a"), hot), 0.46)

func _piece(s: int, i: int) -> int:
	return absi(hash(s * 7919 + i * 104729))

func _scene(real: float) -> void:
	var calm := 1.0 if BT.motion() else 0.0
	var rate := game.drill_rate()
	var goal := _target()
	if absf(goal - scroll) > 8.0:
		scroll = goal - signf(goal - scroll) * 8.0 if calm > 0.0 else goal
	scroll = lerpf(scroll, goal, 1.0 - exp(-real * 7.0))
	_kick = move_toward(_kick, 0.0, real * 60.0)
	_shake = move_toward(_shake, 0.0, real * 26.0)
	_flash = maxf(_flash - real * 2.4, 0.0)
	_again -= real
	var speed := 0.0 if game.at_centre else clampf(log(1.0 + rate) * 0.35, 0.3, 2.6) + _kick * 0.35
	_turn += real * speed * (4.0 if calm > 0.0 else 1.0)
	target = Vector3(sin(_clock * 90.0), cos(_clock * 77.0), 0) * 0.012 * _shake * calm + Vector3(0, 1.2, 0)
	_light_up()
	_rock(calm)
	_surface(calm)
	_update_spark(real)
	_lamp.position = Vector3(sin(yaw) * 2.6, 2.4, cos(yaw) * 2.6)
	_lamp.light_energy = 0.55 + 3.0 * _flash
	if game.at_centre:
		put("core", Vector3(0, 1.2, 0), _clock * 0.3, 2.3 + 0.1 * sin(_clock * 2.0) * calm)
		return
	_rig(speed, calm)
	_machines(calm)
	_life(calm)
	for o in _loot:
		o.t += real * 1.1
		o.p += o.v * real
		o.v.y -= 9.0 * real
		put(o.ore, o.p, o.t * 7.0, 1.5 * (1.0 - o.t * o.t), Color(0, 0, 0.2, 0))
	_loot = _loot.filter(func(o: Dictionary) -> bool: return o.t < 1.0)

func _rock(calm: float) -> void:
	var now := int(scroll)
	var here := clampi(game.layer_of(clampi(now, 0, game.total_strata() - 1)), 0, 7)
	for s in range(maxi(now - 6, 0), mini(now + 5, game.total_strata())):
		var l := game.layer_of(s)
		var bottom := (scroll - s - 1) * STEP
		var above := s <= now and bottom + STEP > 0.3
		var below := bottom + STEP < STEP + 0.3
		var c := Color(ROCK[l])
		var ore: String = game.cfg.layers[l].ore
		for i in ROUND:
			var h := _piece(s, i)
			var a := (i + 0.5 * (s % 2)) * TAU / ROUND
			var out := Vector3(sin(a), 0, cos(a))
			var face := out.dot(cam.basis.z)
			# Above the floor the far side is seen from inside, below it the near side from outside.
			var inside := above and face < 0.12
			if not inside and not (below and face > -0.12):
				continue
			var at := out * (WIDE + (0.25 if inside else -0.25)) + Vector3(0, minf(bottom, -STEP + 0.12) if not inside else bottom, 0)
			var turn := a + PI if inside else a
			var shape: String = ("lump" if l in [0, 1, 6] else "block") + str(1 + h % 2)
			put(shape, at, turn, 1.16, Color(0, 0, 0.1 if l >= 5 else 0.0, 0), c.lightened(0.05 * (h % 4)).darkened(0.06 * (s % 2)))
			var to := -out if inside else out
			if h % 4 == 0:
				var b := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 1.15)
				put_t(ore, Transform3D(b.scaled(Vector3.ONE * (0.95 + 0.1 * (h % 5))), at + to * 0.42 + Vector3(0, 0.45 + 0.03 * (h % 9), 0)), Color(0, 0, 0.12 + 0.12 * sin(_clock * 2.0 + h % 7) * calm, 0))
			elif h % 5 == 1 and l >= 3:
				put("seam", at + to * 0.12, turn, 1.1, Color(0, 0, 0.15 * sin(_clock * 2.4 + i) * calm, 0), Color(game.cfg.layers[l].tint))
			elif h % 7 == 2 and l < 2:
				put("bone" if h % 2 else "shellfossil", at + to * 0.62 + Vector3(0, 0.6, 0), turn, 0.9)
	# The floor of the shaft, a little different on each level.
	var c := Color(ROCK[here])
	put_t("disc", Transform3D(Basis.from_scale(Vector3(WIDE + 0.1, 0.5, WIDE + 0.1)), Vector3(0, 0, 0)), Color(0, 0, 0, 0), c.darkened(0.12))
	put_t("crust", Transform3D(Basis(Vector3.UP, now * 1.3).scaled(Vector3(3.35, 1.1, 3.35)), Vector3(0, 0.0, 0)), Color(0, 0, 0.08 if here >= 5 else 0.0, 0), c.lightened(0.08))
	if game.at_centre:
		return
	# Cracks grow from the drill as the rock gets weak.
	var f := clampf(game.damage / game.max_hp(), 0.0, 1.0)
	var glow := Color("ffb04a") if here >= 3 else Color("2a1810")
	for i in 9:
		var h := _piece(game.stratum, i + 50)
		var k := (1.0 + (h % 90) / 60.0) * f
		if k > 0.1:
			put("crack", Vector3(sin(i * 0.7) * 0.3, 0.26, cos(i * 0.7) * 0.3), i * 0.7 - PI * 0.5 + (h % 10) * 0.04, k, Color(0, 0, 0, 0), glow)

## Grass, trees, clouds and the workers' huts, as long as the day is still in sight.
func _surface(calm: float) -> void:
	var y := scroll * STEP
	if y > 9.0:
		return
	put("land", Vector3(0, y, 0), yaw, 1.0)
	for i in 46:
		var a := i * 2.17
		var r := WIDE + 1.3 + 0.2 * i
		var p := Vector3(sin(a) * r, y, cos(a) * r)
		if p.dot(cam.basis.z) < -1.0:
			put(["tree", "bush", "flower", "pine", "grass", "hut", "grass", "rock"][i % 8] if i != 8 else "crane", p, a if i != 8 else a + PI, [1.5, 1.1, 1.0, 1.7, 1.2, 1.2, 1.2, 0.9][i % 8], Color(i, 0, 0, 0))
	for i in 7:
		var a := i * 0.9 + _clock * 0.012 * calm
		var p := Vector3(sin(a) * 21.0, y + 6.5 + i % 3 * 1.5, cos(a) * 21.0)
		if not hides(p):
			put("cloud", p, a, 2.6)

func _rig(speed: float, calm: float) -> void:
	_rig_yaw = lerp_angle(_rig_yaw, yaw + 0.35 * sin(_clock * 0.4), 0.05)
	var shake := Vector3(sin(_clock * 47.0), cos(_clock * 53.0), sin(_clock * 41.0)) * minf(speed, 2.0) * 0.012 * calm
	var at := Vector3(0, 0.98 - _kick * 0.02, 0) + shake
	put("rig", at, _rig_yaw, 1.05, Color(0, 0, 0.02 * _kick, 0))
	put("cone", at, -_turn, 1.05)
	if calm > 0.0:
		for i in 9:
			var u := fmod(_clock * (1.1 + 0.05 * i) + i * 0.37, 1.0)
			var a := i * 2.4 + floorf(_clock * 1.1 + i * 0.37)
			put("chunk", Vector3(sin(a) * (0.35 + 1.3 * u), 0.2 + 1.5 * u - 1.9 * u * u, cos(a) * (0.35 + 1.3 * u)), _clock * 6.0 + i, 0.75 * (1.0 - u * 0.7), Color(0, 0, 0, 0), Color(ROCK[game.layer()]).lightened(0.15))
		for k in [-1.0, 1.0]:
			for i in 3:
				var u := fmod(_clock * 0.8 + i * 0.33, 1.0)
				var s: Vector3 = Basis(Vector3.UP, _rig_yaw) * Vector3(0.55 * k, 2.95, -0.36)
				put("puff", at + s + Vector3(0.15 * sin(u * 5.0 + i), u * 1.3, 0), i, 0.3 + 0.6 * u * (1.0 - u) * 2.0, Color(0, 0, 0, 0), Color("c8d0d8").darkened(0.2))

func _machines(calm: float) -> void:
	var i := 0
	for m in game.cfg.machines:
		if game.machines.level(m.id) > 0:
			var a := i * TAU / 5.0 + 0.7
			var p := Vector3(sin(a), 0, cos(a)) * 2.95 + Vector3(0, 0.22, 0)
			var go := 1.0 + game.machines.level(m.id) * 0.02
			match m.id:
				"mole":
					# The mole drives round and round the rig.
					var w := _clock * 0.5 * calm + a
					p = Vector3(sin(w), 0, cos(w)) * 2.3 + Vector3(0, 0.24 + 0.03 * sin(_clock * 21.0) * calm, 0)
					put("mole", p, w + PI * 0.5, 0.8)
					put_t("mole_bit", Transform3D(Basis(Vector3.UP, w + PI * 0.5).scaled(Vector3.ONE * 0.8), p + Vector3(cos(w), 0, -sin(w)) * 0.42 + Vector3(0, 0.34, 0)))
				"hammer":
					var u := fmod(_clock * 1.6 * go, 1.0)
					var up := (0.75 * sin(minf(u / 0.75, 1.0) * PI * 0.5) if u < 0.75 else 0.75 * (1.0 - (u - 0.75) / 0.25)) * calm
					put("hammer", p, a, 0.95)
					put("hammer_bit", p + Vector3(0, up, 0), a, 0.95)
					if u > 0.94:
						put("puff", p + Vector3(0, 0.1, 0), 0.0, 1.4, Color(0, 0, 0, 0), Color(ROCK[game.layer()]).lightened(0.3))
				"laser":
					_gun("laser", "laser_top", p, a, Color("ff5a2a"), 0.6, calm)
				"thumper":
					put("thumper", p + Vector3(0, 0.1 * absf(sin(_clock * 5.0)) * calm, 0), a, 0.9, Color(0, 0, 0.2 * absf(sin(_clock * 5.0)), 0))
					for k in 3:
						var u := fmod(_clock * 0.9 + k * 0.33, 1.0)
						put("wave", p + Vector3(0, 0.12, 0), 0.0, 1.5 * u, Color(0, 0, 0.3, 0))
				"plasma":
					_gun("plasma", "plasma_top", p, a, Color("f07aff"), 0.72, calm)
		i += 1

## A machine with a beam that burns a spot into the floor.
func _gun(foot: String, head: String, p: Vector3, a: float, c: Color, high: float, calm: float) -> void:
	var to := Vector3(sin(a + 1.3), 0, cos(a + 1.3)) * (2.5 + 0.3 * sin(_clock * 1.3 + a) * calm) + Vector3(0, 0.25, 0)
	var eye := p + Vector3(0, high + 0.2, 0)
	var d := to - eye
	put(foot, p, a + 1.9, 0.9)
	var b := Basis.looking_at(-d.normalized(), Vector3.UP)
	put_t(head, Transform3D(b.scaled(Vector3.ONE * 0.9), eye))
	var on := 0.6 + 0.4 * sin(_clock * 17.0)
	put_t("beam", Transform3D(b.scaled_local(Vector3(0.7 + on, 0.7 + on, d.length())), eye), Color(0, 0, on * 0.5, 0), c)
	if calm > 0.0:
		for k in 4:
			var u := fmod(_clock * 1.7 + k * 0.25, 1.0)
			put("bit", to + Vector3(sin(k * 1.9 + a) * 0.5 * u, 0.9 * u - 0.9 * u * u, cos(k * 1.9 + a) * 0.5 * u), _clock * 9.0, 1.1 * (1.0 - u), Color(0, 0, 0.8, 0), c.lightened(0.3))

## Two helpers run about; drops fall high up, glowing bubbles rise further down.
func _life(calm: float) -> void:
	for i in 2:
		var w := -_clock * (0.28 + 0.05 * i) * calm + i * 2.9 + 1.0
		var stop := smoothstep(0.0, 0.4, sin(_clock * 0.5 + i * 2.0))
		put(["digger", "digger2"][i], Vector3(sin(w) * 3.6, 0.2 + 0.12 * absf(sin(_clock * 7.0 + i)) * calm * (1.0 - stop), cos(w) * 3.6), lerp_angle(w - PI * 0.5, w + PI, stop), 0.72, Color(_clock * 8.0 + i, calm * (1.0 - 0.4 * stop), 0, 0))
	if calm == 0.0:
		return
	var l := game.layer()
	var c := Color(game.cfg.layers[l].tint)
	for k in 12:
		var a := k * 2.4
		var r := 1.8 + 2.0 * fmod(k * 0.3819, 1.0)
		var u := fmod(_clock * (0.2 + 0.02 * (k % 4)) + k * 0.217, 1.0)
		if l < 2:
			if scroll > 4.0:
				put("bit", Vector3(sin(a) * r, 5.0 * (1.0 - u * u), cos(a) * r), 0.0, 0.5, Color(0, 0, 0.4, 0), Color("9adfff"))
		else:
			put("puff", Vector3(sin(a) * r + 0.2 * sin(u * 9.0), 0.2 + u * 4.5, cos(a) * r), a, 0.32 * sin(u * PI), Color(0, 0, 0, 0), c.lerp(Color("ffb04a"), 0.4))

# --- Digging ----------------------------------------------------------------

func _tap(at: Vector2) -> void:
	_hit(at, true)

func _hold(at: Vector2) -> void:
	if BT.settings.get_value("hold_to_dig") and _again <= 0.0:
		_again = 0.19
		_hit(at, false)

func stop_holding() -> void:
	_pressed = false

func dig_with_key() -> void:
	_hit(spot(_spark), true)

func _hit(at: Vector2, can_spark: bool) -> void:
	if game.at_centre:
		return
	var spark := can_spark and _spark_on and at.distance_to(spot(_spark)) < SPARK_RADIUS
	if spark:
		_spark_on = false
		_spark_wait = randf_range(0.9, 1.8)
	_kick = minf(_kick + (7.0 if spark else 4.0), 12.0)
	dug.emit(spark)
	var d := game.tap(spark)
	var p := _spark if spark else Vector3(randf_range(-0.9, 0.9), 0.4, randf_range(-0.9, 0.9))
	chips(p, 16 if spark else 7)
	float_text(BTNumber.short(d), p + Vector3(0, 0.6, 0), Palette.GOLD if spark else Color.WHITE, 46 if spark else 30)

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
			# Always on the side of the player, where a finger can reach it.
			var a := yaw + randf_range(-1.1, 1.1)
			_spark = Vector3(sin(a), 0, cos(a)) * randf_range(1.7, 2.7) + Vector3(0, 0.55, 0)

# --- Effects ----------------------------------------------------------------

func chips(at: Vector3, amount: int) -> void:
	burst(at, Color(ROCK[game.layer()]).lightened(0.2), amount, 3.6, 9.0)

func rock_broke(ore: String, count: int) -> void:
	_shake = 5.0
	chips(Vector3(0, 0.4, 0), 26)
	if _loot.size() < 20 and BT.motion():
		for i in mini(count, 4):
			var a := randf() * TAU
			_loot.append({"ore": ore, "p": Vector3(sin(a), 0.3, cos(a)), "v": Vector3(sin(a) * 1.6, randf_range(4.5, 6.5), cos(a) * 1.6), "t": 0.0})

func explode() -> void:
	_shake = 16.0
	_flash = 1.0
	for i in 5:
		var a := i * 1.26
		burst(Vector3(sin(a) * 2.0, 0.4, cos(a) * 2.0), [Color("ffcf4a"), Color("ff8a1e"), Color("fff0b0")][i % 3], 24, 5.5, 7.0)

func float_text(text: String, at: Vector3, color: Color, font_size: int) -> void:
	if _float.size() < 24:
		say(at, text, color, font_size)

func _over() -> void:
	if _flash > 0.0:
		over.draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.85, 0.5, 0.45 * _flash))
	if _spark_on:
		var at := spot(_spark)
		var fade := clampf(minf(_spark_age * 6.0, (3.2 - _spark_age) * 3.0), 0.0, 1.0)
		var pulse := 1.0 + (0.14 * sin(_clock * 8.0) if BT.motion() else 0.0)
		for i in 5:
			over.draw_circle(at, (20.0 + i * 12.0) * pulse, Color(1.0, 0.85, 0.3, 0.13 * fade))
		over.draw_arc(at, 34.0 * pulse, 0, TAU, 32, Color(1, 1, 1, fade), 5.0, true)
		var star := PackedVector2Array()
		for i in 8:
			star.append(at + Vector2.from_angle(i * PI / 4.0 + (_clock if BT.motion() else 0.0)) * (22.0 if i % 2 == 0 else 8.0))
		over.draw_colored_polygon(star, Color(1.0, 0.97, 0.75, fade))
