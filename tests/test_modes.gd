extends RefCounted
## The three modes on their real maps.


func test_maps_and_modes() -> void:
	for mode in Defs.MODE_ORDER:
		var md: Dictionary = Defs.MODES[mode]
		var w := World.load_map(md["map"])
		T.check(w.id == md["map"], mode + ": map loaded")
		T.check(w.points.has(md["well"]), mode + ": its well " + md["well"])
		var specs := Roster.make(Rules.defaults(), mode, [])
		var m := T.match_on(w, specs, mode)
		var sim: Sim = m[0]
		T.eq(sim.b_pos, w.points[md["well"]], mode + ": the bucket at its well")
		for t in 2:
			T.check(w.inside(w.goals[t]["pos"]), mode + ": goal inside")
			for s in w.spawns[t]:
				T.check(w.clear(s, 0.5), mode + ": spawn clear %s" % s)
		T.eq(sim.can_score(Defs.BOLOGNA), md["sym"], mode + ": who scores")
		T.check(sim.can_score(Defs.MODENA), mode + ": Modena scores")


func test_time_limit_winners() -> void:
	var w := World.flat()
	var specs := [{"id": 1, "team": 0, "cls": "fante", "owner": 1}, {"id": 2, "team": 1, "cls": "fante", "owner": 1}]
	var m := T.match_on(w, specs, "zappolino", {"time_limit": 1})
	T.run(m[0], m[1], 61.0, 0.25)
	T.eq(m[0].phase, "end", "ended on time")
	T.eq(m[0].winner, Defs.BOLOGNA, "Bologna held the field")
	var m2 := T.match_on(w, specs, "secchia", {"time_limit": 1})
	T.run(m2[0], m2[1], 61.0, 0.25)
	T.eq(m2[0].winner, -1, "a draw at 0-0")
