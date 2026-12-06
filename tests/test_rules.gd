extends RefCounted


func test_defaults_and_presets() -> void:
	var d := Rules.defaults()
	T.eq(d["team_size"], 6, "team size")
	T.eq(Rules.preset_of(d), "classica", "defaults are classica")
	for p in Rules.PRESET_ORDER:
		T.eq(Rules.preset_of(Rules.preset(p)), p, "preset " + p)
	var mix := Rules.preset("arcade")
	mix["friendly_fire"] = true
	T.eq(Rules.preset_of(mix), "", "a mix is no preset")


func test_sanitize() -> void:
	var r := Rules.sanitize({"team_size": 99, "respawn_time": -3, "pass": 0, "bot_level": 7, "nonsense": 1})
	T.eq(r["team_size"], 8, "clamped up")
	T.eq(r["respawn_time"], 2, "clamped down")
	T.eq(r["pass"], false, "number to bool")
	T.eq(r["bot_level"], 2, "enum clamped")
	T.check(not r.has("nonsense"), "unknown dropped")
	var none := {}
	for c in Defs.CLASS_ORDER:
		none["class_" + c] = false
	T.eq(Rules.classes(Rules.sanitize(none)), ["fante"], "a class always remains")
	T.eq(Rules.sanitize("junk"), Rules.defaults(), "junk gives defaults")


func test_diff_roundtrip() -> void:
	var r := Rules.preset("caos")
	var d := Rules.diff(r)
	T.check(d.size() > 0, "diff not empty")
	T.eq(Rules.sanitize(d), r, "diff restores")


func test_team_sizes() -> void:
	var r := Rules.defaults()
	T.eq(Rules.team_sizes(r, "secchia"), [6, 6], "symmetric")
	T.eq(Rules.team_sizes(r, "zappolino"), [7, 6], "Modena outnumbered")
	T.eq(Rules.team_sizes(r, "corsa"), [6, 6], "even in the chase: Bologna had been routed")
	r["historic_numbers"] = false
	T.eq(Rules.team_sizes(r, "zappolino"), [6, 6], "even when turned off")
	T.eq(Rules.for_mode("classica", "corsa")["defender_saves"], false, "the chase proposes its own rules")


func test_roster_fills_and_respects_classes() -> void:
	var r := Rules.defaults()
	r["class_cavaliere"] = false
	r["class_balestriere"] = false
	var specs := Roster.make(r, "secchia", [{"owner": 1, "team": 1, "cls": "cavaliere"}])
	T.eq(specs.size(), 12, "filled to 6 a side")
	for s in specs:
		T.check(s["cls"] != "cavaliere" and s["cls"] != "balestriere", "disabled class used: " + s["cls"])
	T.eq(specs[0]["bot"], false, "the human first")
	r["bots"] = false
	T.eq(Roster.make(r, "secchia", [{"owner": 1, "team": 0}]).size(), 1, "no bots when off")
