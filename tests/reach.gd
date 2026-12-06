extends SceneTree
## Diagnostic: how long a lone spearman of each side takes to reach the well and to bring the
## bucket home (the bots' own steering), per mode: the symmetric mode's well must be fair.
##   sh tools/godot.sh --headless -s tests/reach.gd -- [mode]
func _init() -> void:
	var mode: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "secchia"
	for t in 2:
		var w := World.load_map(Defs.MODES[mode]["map"])
		var bus := Bus.new()
		var sim := Sim.new()
		sim.bus = bus
		bus.sim = sim
		var specs := [{"id": 1, "team": t, "cls": "fante", "owner": 1, "bot": true}, {"id": 2, "team": 1 - t, "cls": "fante", "owner": 1, "bot": true}]
		sim.setup(w, Rules.defaults(), mode, specs, 0, 1)
		var bots := Bots.new(sim, 1, 1)
		sim.fighters[2].pos = Vector2(0, 500)
		sim.fighters[2].down = true
		sim.fighters[2].back_at = 99999999
		var i := 0
		while sim.b_state == Sim.B.WELL and i < 4000:
			bus.advance(0.05)
			bots.think(0.05)
			sim.step(0.05)
			bus.flush()
			i += 1
		var home := 0
		while sim.b_state == Sim.B.CARRIED and sim.score[t] == 0 and home < 4000:
			bus.advance(0.05)
			bots.think(0.05)
			sim.step(0.05)
			bus.flush()
			home += 1
		print("%s %s: to the well %.1f s, home %.1f s, score %s" % [mode, Defs.TEAM_IDS[t], i * 0.05, home * 0.05, sim.score])
	quit()
