class_name DeepEarthGame
extends RefCounted
## All rules for Deep Earth. No drawing and no input, so it can be tested and
## simulated quickly without a screen.

signal stratum_broken(index: int, coins: float, ore: String, ore_count: int)
signal layer_entered(layer: int)
signal find_made(id: String)
signal achievement(id: String)
signal centre_reached

const CONFIG := "res://configurations/game.json"
const SAVE_VERSION := 1

var cfg: Dictionary
var wallet := BTWallet.new()
var ores := BTInventory.new()
var upgrades: BTLevels
var machines: BTLevels
var parts: BTCrafting
var stats := BTStats.new()
var missions: BTMissions
var achievements: BTAchievements
var finds := {}
var stratum := 0
var damage := 0.0
var dynamite_wait := 0.0
var rng := RandomNumberGenerator.new()
var at_centre := false

func _init() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	upgrades = BTLevels.new(cfg.upgrades)
	machines = BTLevels.new(cfg.machines)
	parts = BTCrafting.new(cfg.parts)
	missions = BTMissions.new(cfg.missions)
	achievements = BTAchievements.new(cfg.achievements)
	upgrades.levels["pick"] = 1
	rng.randomize()

# --- Where we are -----------------------------------------------------------

func per_layer() -> int:
	return int(cfg.strata_per_layer)

func total_strata() -> int:
	return per_layer() * cfg.layers.size()

func layer_of(s: int) -> int:
	return clampi(s / per_layer(), 0, cfg.layers.size() - 1)

func layer() -> int:
	return layer_of(stratum)

func _between(key: String, last: float, s: float) -> float:
	if s >= total_strata():
		return last
	var l := layer_of(int(s))
	var a := float(cfg.layers[l][key])
	var b := float(cfg.layers[l + 1][key]) if l + 1 < cfg.layers.size() else last
	return lerpf(a, b, (s - l * per_layer()) / per_layer())

func depth_km(s := -1.0) -> float:
	return _between("top_km", float(cfg.centre_km), float(stratum) + damage / max_hp() if s < 0.0 else s)

func temperature() -> float:
	return _between("temp_c", float(cfg.centre_temp_c), float(stratum))

func max_hp(s := -1) -> float:
	return float(cfg.hp_base) * pow(float(cfg.hp_growth), stratum if s < 0 else s)

# --- Strength ---------------------------------------------------------------

func crystal_bonus() -> float:
	return 1.0 + float(cfg.crystal_power) * wallet.get_amount("crystals")

func global_bonus() -> float:
	return crystal_bonus() * (2.0 if parts.is_made("iron_heart") else 1.0)

func heat_needed() -> int:
	var need := maxi(layer() - 2, 0) * 3
	return maxi(need - 3, 0) if parts.is_made("heat_shield") else need

## 1.0 when the rig is cool enough, down to 0.25 when it is badly overheated.
func heat_factor() -> float:
	var need := heat_needed()
	if need <= 0:
		return 1.0
	return clampf(0.25 + 0.75 * upgrades.level("cooling") / need, 0.25, 1.0)

func _level_power(level: int) -> float:
	return level * pow(2.0, floorf(level / 10.0))

func tap_damage() -> float:
	var p := 2.0 * _level_power(upgrades.level("pick"))
	if parts.is_made("flint_tip"):
		p *= 2.0
	return (p + auto_rate() * 0.06) * global_bonus() * heat_factor()

func auto_rate() -> float:
	var d := 3.0 * _level_power(upgrades.level("drill"))
	if parts.is_made("coal_boiler"):
		d *= 1.5
	if parts.is_made("green_bearings"):
		d *= 2.0
	var m := BTAutomation.total_rate(machines)
	if parts.is_made("gold_contacts"):
		m *= 1.5
	return d + m

func drill_rate() -> float:
	return auto_rate() * global_bonus() * heat_factor()

func spark_multiplier() -> float:
	return 12.0 if parts.is_made("blue_lens") else 6.0

func value_bonus() -> float:
	return (1.0 + 0.15 * upgrades.level("cart")) * (1.0 + 0.05 * finds.size()) * crystal_bonus()

func stratum_value(s: int) -> float:
	return float(cfg.value_base) * pow(float(cfg.value_growth), s) * value_bonus()

func dynamite_damage() -> float:
	return (drill_rate() + tap_damage() * 3.0) * float(cfg.dynamite_seconds)

# --- Actions ----------------------------------------------------------------

## Returns the damage dealt. `spark` is a hit on the glowing weak spot.
func tap(spark := false) -> float:
	if at_centre:
		return 0.0
	var d := tap_damage() * (spark_multiplier() if spark else 1.0)
	stats.add("taps")
	if spark:
		stats.add("sparks")
	_hurt(d)
	_check()
	return d

func blast() -> bool:
	if dynamite_wait > 0.0 or at_centre:
		return false
	dynamite_wait = float(cfg.dynamite_cooldown)
	stats.add("blasts")
	_hurt(dynamite_damage())
	_check()
	return true

func buy_upgrade(id: String, count := 1) -> bool:
	if not upgrades.buy(id, wallet, count):
		return false
	stats.add("upgrades", count)
	_check()
	return true

func buy_machine(id: String, count := 1) -> bool:
	if not machine_unlocked(id) or not machines.buy(id, wallet, count):
		return false
	stats.add("machines", count)
	_check()
	return true

## Each machine appears once the one before it is owned.
func machine_unlocked(id: String) -> bool:
	var previous := ""
	for m in cfg.machines:
		if m.id == id:
			return previous == "" or machines.level(previous) > 0 or machines.level(id) > 0
		previous = m.id
	return false

func craft(id: String) -> bool:
	if not parts.craft(id, ores):
		return false
	stats.add("crafted")
	_check()
	return true

func mission_reward() -> float:
	var d := missions.current()
	return 0.0 if d.is_empty() else stratum_value(mini(stratum, total_strata() - 1)) * float(d.reward)

func claim_mission() -> float:
	var coins := mission_reward()
	if missions.claim(stats).is_empty():
		return 0.0
	_earn(coins)
	return coins

func crystals_on_return() -> int:
	if stratum < per_layer() * 3:
		return 0
	var n := 5.0 + pow((stratum - per_layer() * 3) / 5.0, 1.35)
	if at_centre:
		n *= 1.5
	if parts.is_made("core_frame"):
		n *= 1.25
	return int(n)

## Start again from the surface. Crystals, museum finds and parts stay.
func return_to_surface() -> int:
	var n := crystals_on_return()
	if n <= 0:
		return 0
	wallet.clear("coins")
	wallet.add("crystals", n)
	upgrades.from_dict({"pick": 1})
	machines.from_dict({})
	ores.clear()
	stratum = 0
	damage = 0.0
	dynamite_wait = 0.0
	at_centre = false
	stats.add("returns")
	_check()
	return n

func tick(delta: float) -> void:
	dynamite_wait = maxf(dynamite_wait - delta, 0.0)
	if at_centre:
		return
	var r := drill_rate()
	if r > 0.0:
		_hurt(r * delta)
		_check()

## Progress made while the game was closed. Returns what to show the player.
func apply_offline(seconds: float) -> Dictionary:
	var from := stratum
	var before := wallet.get_amount("coins")
	dynamite_wait = maxf(dynamite_wait - seconds, 0.0)
	if seconds >= 60.0 and drill_rate() > 0.0:
		# Small steps, because heat and layers change the speed on the way down.
		var steps := 240
		for i in steps:
			if at_centre:
				break
			_hurt(drill_rate() * seconds / steps * float(cfg.offline_efficiency))
		_check()
	return {"seconds": seconds, "strata": stratum - from, "coins": wallet.get_amount("coins") - before}

func _hurt(amount: float) -> void:
	damage += maxf(amount, 0.0)
	while damage >= max_hp() and not at_centre:
		damage -= max_hp()
		_break()
	if at_centre:
		damage = 0.0

func _break() -> void:
	var s := stratum
	var l := layer_of(s)
	var coins := stratum_value(s)
	var ore := str(cfg.layers[l].ore)
	var n := rng.randi_range(1, 3)
	_earn(coins)
	ores.add(ore, n)
	stats.add("strata")
	stratum += 1
	stats.raise_to("deepest", stratum)
	stratum_broken.emit(s, coins, ore, n)
	_look_for_find(s, l)
	if stratum >= total_strata():
		at_centre = true
		stats.add("centre")
		centre_reached.emit()
	elif layer_of(stratum) != l:
		layer_entered.emit(layer_of(stratum))

func _look_for_find(s: int, l: int) -> void:
	var missing := []
	for f in cfg.finds:
		if int(f.layer) == l and not finds.has(f.id):
			missing.append(f.id)
	if missing.is_empty():
		return
	var step := s % per_layer()
	var chance := 0.05 * (1.0 + 0.3 * upgrades.level("scanner"))
	# Never let a layer pass without both of its finds.
	var due := (step >= 11 and missing.size() == 2) or step == per_layer() - 2
	if step >= 3 and (due or rng.randf() < chance):
		var id := str(missing[0])
		finds[id] = true
		stats.add("finds")
		find_made.emit(id)

func _earn(coins: float) -> void:
	wallet.add("coins", coins)
	stats.add("coins", coins)

func _check() -> void:
	for id in achievements.check(stats):
		achievement.emit(id)

# --- Save -------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"time": Time.get_unix_time_from_system(), "stratum": stratum, "damage": damage,
		"wait": dynamite_wait, "wallet": wallet.to_dict(), "ores": ores.to_dict(),
		"upgrades": upgrades.to_dict(), "machines": machines.to_dict(), "parts": parts.to_dict(),
		"stats": stats.values.duplicate(), "missions": missions.to_dict(),
		"achievements": achievements.done.duplicate(), "finds": finds.duplicate(),
	}

func from_dict(d: Dictionary) -> void:
	stratum = clampi(int(d.get("stratum", 0)), 0, total_strata())
	at_centre = stratum >= total_strata()
	damage = 0.0 if at_centre else clampf(float(d.get("damage", 0.0)), 0.0, max_hp() * 0.999)
	dynamite_wait = clampf(float(d.get("wait", 0.0)), 0.0, float(cfg.dynamite_cooldown))
	wallet.from_dict(d.get("wallet", {}))
	ores.from_dict(d.get("ores", {}))
	upgrades.from_dict(d.get("upgrades", {}))
	upgrades.levels["pick"] = maxi(upgrades.level("pick"), 1)
	machines.from_dict(d.get("machines", {}))
	parts.from_dict(d.get("parts", {}))
	stats.values = d.get("stats", {}).duplicate()
	missions.from_dict(d.get("missions", {}))
	achievements.from_dict(d.get("achievements", {}))
	finds.clear()
	for f in cfg.finds:
		if d.get("finds", {}).get(f.id, false):
			finds[f.id] = true
