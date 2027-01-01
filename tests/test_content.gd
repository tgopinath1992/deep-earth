extends BTTest
## Every id in the data must have art and words in every language.

func test_text_and_art() -> void:
	var g := DeepEarthGame.new()
	var keys := []
	for l in g.cfg.layers:
		keys += ["layer." + l.id, "layer." + l.id + ".fact", "ore." + l.ore]
		ok(ResourceLoader.exists("res://assets/ores/%s.webp" % l.ore), "ore art " + l.ore)
		ok(ResourceLoader.exists("res://assets/layers/%s.webp" % l.id), "layer art " + l.id)
	for f in g.cfg.finds:
		keys += ["find." + f.id, "find." + f.id + ".fact"]
		ok(ResourceLoader.exists("res://assets/finds/%s.webp" % f.id), "find art " + f.id)
	for m in g.cfg.machines:
		keys.append("machine." + m.id)
		ok(ResourceLoader.exists("res://assets/machines/%s.webp" % m.id), "machine art " + m.id)
	for u in g.cfg.upgrades:
		keys += ["up." + u.id, "up." + u.id + ".info"]
	for p in g.cfg.parts:
		keys += ["part." + p.id, "part." + p.id + ".info"]
	for m in g.cfg.missions:
		keys.append("mission." + m.id)
	for a in g.cfg.achievements:
		keys += ["ach." + a.id]
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://localization/en.json"))
	for k in keys:
		ok(base.has(k), "English text " + k)
	for code in ["ta"]:
		var t: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://localization/%s.json" % code))
		for k in base:
			ok(t.has(k), "%s text %s" % [code, k])
			for part in str(base[k]).split("{").slice(1):
				var slot := "{" + part.split("}")[0] + "}"
				ok(str(t.get(k, "")).contains(slot), "%s keeps %s in %s" % [code, slot, k])
