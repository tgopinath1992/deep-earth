extends BTTest

func make() -> DeepEarthGame:
	var g := DeepEarthGame.new()
	g.rng.seed = 7
	return g

func test_first_taps_break_rock() -> void:
	var g := make()
	for i in 7:
		g.tap()
	eq(g.stratum, 1)
	ok(g.wallet.get_amount("coins") > 0, "pays coins")
	ok(g.ores.count("flint") > 0, "gives ore")

func test_drill_works_alone() -> void:
	var g := make()
	g.wallet.add("coins", 1000)
	ok(g.buy_upgrade("drill"), "buy drill")
	g.tick(10.0)
	ok(g.stratum > 0, "drill dug by itself")

func test_depth_is_real() -> void:
	var g := make()
	eq(g.depth_km(), 0.0)
	near(g.depth_km(75), 35.0)
	near(g.depth_km(150), 2891.0)
	near(g.depth_km(200), 6371.0)
	var last := -1.0
	for s in 201:
		ok(g.depth_km(s) > last, "depth always grows at %d" % s)
		last = g.depth_km(s)

func test_heat_and_cooling() -> void:
	var g := make()
	eq(g.heat_factor(), 1.0)
	g.stratum = 75
	eq(g.heat_factor(), 0.25)
	g.upgrades.levels["cooling"] = 3
	eq(g.heat_factor(), 1.0)

func test_machines_unlock_in_order() -> void:
	var g := make()
	g.wallet.add("coins", 1e9)
	ok(not g.buy_machine("hammer"), "hammer locked")
	ok(g.buy_machine("mole"), "mole")
	ok(g.buy_machine("hammer"), "hammer open")

func test_dynamite_cooldown() -> void:
	var g := make()
	ok(g.blast(), "first")
	ok(not g.blast(), "must wait")
	g.tick(46.0)
	ok(g.blast(), "ready again")

func test_centre_and_return() -> void:
	var g := make()
	eq(g.return_to_surface(), 0, "too early")
	g._hurt(1e300)
	ok(g.at_centre, "reached the centre")
	eq(g.stratum, 200)
	eq(g.finds.size(), 16, "every find is guaranteed")
	near(g.depth_km(), 6371.0)
	eq(g.tap(), 0.0, "nothing left to dig")
	g.ores.add("flint", 20)
	g.craft("flint_tip")
	var n := g.return_to_surface()
	ok(n > 50, "crystals %d" % n)
	eq(g.stratum, 0)
	eq(g.wallet.get_amount("coins"), 0.0)
	eq(g.finds.size(), 16, "museum stays")
	ok(g.parts.is_made("flint_tip"), "parts stay")
	ok(g.global_bonus() > 3.0, "crystals make everything stronger")

func test_save_round_trip() -> void:
	var g := make()
	g._hurt(5000.0)
	g.wallet.add("coins", 500)
	g.buy_upgrade("drill")
	g.buy_machine("mole")
	var h := make()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(h.stratum, g.stratum)
	near(h.damage, g.damage, 0.01)
	near(h.drill_rate(), g.drill_rate())
	eq(h.finds.size(), g.finds.size())
	eq(h.missions.index, g.missions.index)

func test_bad_save_is_safe() -> void:
	var g := make()
	g.from_dict({"stratum": 9999, "damage": -5, "upgrades": {"nope": 3, "cooling": 999}, "wallet": {"coins": -9}})
	eq(g.stratum, 200)
	eq(g.damage, 0.0)
	eq(g.upgrades.level("cooling"), 15)
	eq(g.upgrades.level("pick"), 1)
	eq(g.wallet.get_amount("coins"), 0.0)

func test_offline() -> void:
	var g := make()
	eq(g.apply_offline(3600).strata, 0, "no drill, no progress")
	g.wallet.add("coins", 1000)
	g.buy_upgrade("drill", 5)
	eq(g.apply_offline(30).strata, 0, "short breaks are ignored")
	ok(g.apply_offline(3600).strata > 0, "digs while away")

func test_missions_pay() -> void:
	var g := make()
	eq(g.claim_mission(), 0.0)
	for i in 10:
		g.tap()
	ok(g.claim_mission() > 0.0, "reward")
	eq(g.missions.index, 1)
