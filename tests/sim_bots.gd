extends SceneTree
## Bot against bot, headless: plays matches in every mode and reports how they end.
##   sh tools/godot.sh --headless -s tests/sim_bots.gd -- [matches per mode] [preset] [mode]
## Exits non-zero if a mode's matches do not end, nobody ever scores, or one side always wins.

const DT := 1.0 / 20.0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 10
	var preset: String = args[1] if args.size() > 1 else "classica"
	var only: String = args[2] if args.size() > 2 else ""
	var over := {}
	var base := "res://maps/"
	if args.size() > 3:
		for kv in args[3].split(",", false):
			var p := kv.split("=")
			if p[0] == "maps":
				base = p[1]
				continue
			over[p[0]] = int(p[1]) if p[1].is_valid_int() else (p[1] == "true")
	var bad := 0
	var report := {}
	for mode in Defs.MODE_ORDER:
		if only != "" and mode != only:
			continue
		var res := {"wins": [0, 0], "draws": 0, "goals": [0, 0], "secs": [], "pickups": [0, 0], "passes": [0, 0],
			"drops": [0, 0], "returns": 0, "saves": 0, "falls": [0, 0], "blocks": 0, "bolts": 0, "unfinished": 0,
			"by_class_ko": {}, "by_class_falls": {}}
		var world := World.load_map(Defs.MODES[mode]["map"])
		var t0 := Time.get_ticks_msec()
		var frames := 0
		for k in n:
			var r := Rules.for_mode(preset, mode)
			for k2 in over:
				r[k2] = over[k2]
			var specs := Roster.make(r, mode, [], 1, 100 + k)
			var bus := Bus.new()
			var sim := Sim.new()
			sim.bus = bus
			bus.sim = sim
			world = World.load_map(Defs.MODES[mode]["map"], base)
			sim.setup(world, r, mode, specs, 0, 1000 + k)
			var bots := Bots.new(sim, int(r["bot_level"]), 2000 + k)
			for id in sim.ids:
				sim.fighters[id].bot = true
			var limit := (int(r["time_limit"]) * 60 + 30) / DT if int(r["time_limit"]) > 0 else 20 * 60 / DT
			var i := 0
			while sim.phase != "end" and i < limit:
				bus.advance(DT)
				bots.think(DT)
				sim.step(DT)
				bus.flush()
				i += 1
			frames += i
			if sim.phase != "end":
				res["unfinished"] += 1
			elif sim.winner < 0:
				res["draws"] += 1
			else:
				res["wins"][sim.winner] += 1
			res["secs"].append(snappedf(i * DT, 1))
			for t in 2:
				res["goals"][t] += sim.score[t]
				for key in ["pickups", "passes", "drops", "falls"]:
					res[key][t] += sim.tally[key][t]
			res["returns"] += sim.tally["returns"]
			res["saves"] += sim.tally["saves"]
			res["blocks"] += sim.tally["blocks"]
			res["bolts"] += sim.tally["bolts"]
			for id in sim.ids:
				var f: Fighter = sim.fighters[id]
				res["by_class_ko"][f.cls] = res["by_class_ko"].get(f.cls, 0) + f.st["ko"]
				res["by_class_falls"][f.cls] = res["by_class_falls"].get(f.cls, 0) + f.st["falls"]
		var ms := Time.get_ticks_msec() - t0
		res["ms_per_frame"] = snappedf(float(ms) / maxf(1, frames), 0.01)
		report[mode] = res
		var secs: Array = res["secs"]
		var avg := 0.0
		for s in secs:
			avg += s
		avg /= maxf(1, secs.size())
		print("%-10s %s: Bologna %d, Modena %d, draws %d, unfinished %d | goals %s | avg %.0f s | pickups %s passes %s drops %s returns %d saves %d | falls %s | %.2f ms/frame" % [
			mode, preset, res["wins"][0], res["wins"][1], res["draws"], res["unfinished"], res["goals"], avg,
			res["pickups"], res["passes"], res["drops"], res["returns"], res["saves"], res["falls"], res["ms_per_frame"]])
		print("           knock-outs by class %s, falls by class %s, bolts %d, blocks %d" % [res["by_class_ko"], res["by_class_falls"], res["bolts"], res["blocks"]])
		if res["unfinished"] > 0:
			bad += 1
		if res["goals"][0] + res["goals"][1] == 0:
			print("  !! nobody scored in " + mode)
			bad += 1
		if n >= 6 and (res["wins"][0] == n or res["wins"][1] == n):
			print("  !! one side always wins in " + mode)
			bad += 1
	var f := FileAccess.open("res://build/sim-report-%s.json" % (only if only != "" else "all"), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(report, " "))
	quit(1 if bad > 0 else 0)
