extends BTTest
## Plays the game with a simple sensible player and checks the pace.

static func play(g: DeepEarthGame, limit_s: float, taps_per_second := 3.0) -> Dictionary:
	var t := 0.0
	var marks := {}
	var clock := [0.0]
	var tap_bank := 0.0
	var longest := 0.0
	var last_buy := 0.0
	g.layer_entered.connect(func(l: int) -> void: marks[l] = clock[0])
	while t < limit_s and not g.at_centre:
		var step := 0.5 if t < 600.0 else 2.0
		t += step
		clock[0] = t
		tap_bank += taps_per_second * step
		var n := 0
		while tap_bank >= 1.0:
			tap_bank -= 1.0
			n += 1
			g.tap(n % 6 == 0)
		g.tick(step)
		g.blast()
		g.claim_mission()
		for p in g.cfg.parts:
			g.craft(p.id)
		if shop(g):
			longest = maxf(longest, t - last_buy)
			last_buy = t
	return {"time": t, "marks": marks, "longest_wait": longest}

static func shop(g: DeepEarthGame) -> bool:
	var bought := false
	for i in 40:
		if g.heat_factor() < 1.0 and g.buy_upgrade("cooling"):
			bought = true
			continue
		var best := ""
		var score := 0.0
		var base := g.auto_rate() + g.tap_damage() * 3.0
		for id in ["pick", "drill", "cart"]:
			var c := g.upgrades.next_cost(id)
			g.upgrades.levels[id] = g.upgrades.level(id) + 1
			var gain := (g.auto_rate() + g.tap_damage() * 3.0) / base - 1.0
			g.upgrades.levels[id] -= 1
			if id == "cart":
				gain = 0.10
			if gain / c > score:
				score = gain / c
				best = id
		for m in g.cfg.machines:
			if g.machine_unlocked(m.id):
				var c := g.machines.next_cost(m.id)
				g.machines.levels[m.id] = g.machines.level(m.id) + 1
				var gain := g.auto_rate() / maxf(base, 1.0) - (base - g.tap_damage() * 3.0) / maxf(base, 1.0)
				g.machines.levels[m.id] -= 1
				if gain / c > score:
					score = gain / c
					best = m.id
		if best == "" or not (g.buy_upgrade(best) if g.upgrades.defs.has(best) else g.buy_machine(best)):
			break
		bought = true
	return bought

func test_first_dive() -> void:
	var g := DeepEarthGame.new()
	g.rng.seed = 11
	var r := play(g, 6.0 * 3600)
	var m: Dictionary = r.marks
	print("     pace: ", m, " finished=", g.at_centre, " at ", BTNumber.duration(r.time), " longest wait ", r.longest_wait)
	ok(m.has(1) and m[1] > 20 and m[1] < 300, "sediment in 20 seconds to 5 minutes")
	ok(m.has(3) and m[3] < 2400, "mantle within 40 minutes")
	ok(g.at_centre, "centre within 6 hours of play")
	ok(r.time > 3600, "the dive is not over in an hour")
	ok(r.longest_wait < 1200, "never 20 minutes without something to buy")
	var n := g.return_to_surface()
	var again := play(g, 6.0 * 3600)
	print("     second dive with ", n, " crystals: ", BTNumber.duration(again.time))
	ok(g.at_centre and again.time < r.time * 0.75, "crystals make the next dive clearly faster")
