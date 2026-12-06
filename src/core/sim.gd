class_name Sim
extends RefCounted
## A match. Everything everyone must agree on (hit points, falls, the bucket, the score, the end)
## is built from one ordered stream of events, applied in order by every browser alike (offline:
## src/core/bus.gd; online: the realtime room, src/net/netbus.gd). Where a fighter stands is up to
## its owner: the player's own browser, or the host's for the computer fighters.
##
## Who decides what:
## * moving: each owner moves its own fighters (published on the state channel online);
## * picking up the bucket: a claim, "bucket:<n>": the server gives it to the first to ask;
## * attacks: their owner announces them ("atk"); the referee (the room's host) judges them,
##   looking back REWIND_MS for the others' positions, and announces the hits ("hit");
## * falls, drops, returns, goals, the end: from the referee's events, applied by everyone.

signal fx(kind: String, data: Dictionary)

## True while catching up on old events (a late joiner): the state changes, the show does not.
var quiet := false

enum B { WELL, CARRIED, DROPPED, FLYING }

var world: World
var rules := {}
var mode := "secchia"
var bus = null
var fighters := {}
var ids := []
var score := [0, 0]
var phase := "wait"
var t0 := 0
var t_end := 0
var winner := -1
var end_reason := ""
var end_ts := 0
var host := 1
var seed_value := 0
var rng := RandomNumberGenerator.new()

var b_state := B.WELL
var b_n := 0
var b_pos := Vector2.ZERO
var b_well := Vector2.ZERO
var b_carrier := 0
var b_from := Vector2.ZERO
var b_land := 0
var b_dropped := 0
var b_since := 0

var bolts := []
var tally := {}
var _goal_sent := -1
var _ret_sent := -1
var _end_sent := false
var _rally_local := {}
var _turn := 0
## Online, what each browser's clock decides alone (a fallen fighter's return, the bucket landing,
## the start) waits this long (ms) past its moment; meanwhile an event stamped after the moment
## makes it happen at once. So every browser judges every event by the same state.
var lag_margin := 0


func setup(w: World, r: Dictionary, m: String, specs: Array, start_ms: int, seed_in: int = 1) -> void:
	world = w
	rules = Rules.sanitize(r)
	mode = m if Defs.MODES.has(m) else "secchia"
	world.for_mode(mode)
	seed_value = seed_in
	rng.seed = seed_in
	t0 = start_ms
	var lim: int = rules["time_limit"]
	t_end = t0 + lim * 60000 if lim > 0 else 0
	b_well = world.points.get(Defs.MODES[mode]["well"], Vector2.ZERO)
	b_pos = b_well
	b_state = B.WELL
	b_n = 0
	score = [0, 0]
	phase = "wait"
	winner = -1
	tally = {"pickups": [0, 0], "passes": [0, 0], "drops": [0, 0], "returns": 0, "saves": 0,
		"goals": [0, 0], "falls": [0, 0], "hits": [0, 0], "blocks": 0, "bolts": 0, "carry_ms": [0, 0]}
	fighters.clear()
	ids.clear()
	var counts := [0, 0]
	for s in specs:
		add_fighter(s, counts[int(s["team"])])
		counts[int(s["team"])] += 1


func add_fighter(s: Dictionary, spawn_i: int = -1) -> Fighter:
	var f: Fighter = fighters.get(int(s["id"]))
	var fresh := f == null
	if fresh:
		f = Fighter.new()
		f.id = int(s["id"])
		fighters[f.id] = f
		ids.append(f.id)
		ids.sort()
	f.team = clampi(int(s["team"]), 0, 1)
	var c: String = s.get("cls", "fante")
	f.cls = c if Rules.classes(rules).has(c) else Rules.classes(rules)[0]
	f.owner = int(s.get("owner", 1))
	f.bot = bool(s.get("bot", false))
	f.name = str(s.get("name", ""))
	if fresh:
		f.spawn_i = spawn_i if spawn_i >= 0 else f.id
		f.hp = f.max_hp()
		_place_at_spawn(f)
	return f


func _fx(kind: String, d: Dictionary) -> void:
	if not quiet:
		fx.emit(kind, d)


func is_host() -> bool:
	return bus != null and bus.me == host


func now() -> int:
	return bus.now() if bus != null else 0


func attackers_only() -> bool:
	return not Defs.MODES[mode]["sym"]


## Can this team score? In the symmetric mode both can; otherwise only Modena, the attacker.
func can_score(team: int) -> bool:
	return Defs.MODES[mode]["sym"] or team == Defs.MODENA


func carrier() -> Fighter:
	return fighters.get(b_carrier) if b_state == B.CARRIED else null


func bucket_free() -> bool:
	return b_state == B.WELL or b_state == B.DROPPED


func may_carry(f: Fighter) -> bool:
	if f.down:
		return false
	if f.mounted() and not rules["knight_carry"]:
		return false
	return true


func _spawn_point(f: Fighter) -> Vector2:
	var sp: Array = world.spawns[f.team]
	if sp.is_empty():
		return Vector2.ZERO
	return sp[f.spawn_i % sp.size()]


func _place_at_spawn(f: Fighter) -> void:
	f.pos = world.resolve(_spawn_point(f), f.radius())
	f.vel = Vector2.ZERO
	f.speed = 0.0
	f.kb = Vector2.ZERO
	f.stagger = 0.0
	var to := (b_well - f.pos)
	f.h = to.angle() if to.length() > 1.0 else 0.0
	f.y = world.height_v(f.pos)
	f.hist.clear()


# ---------------------------------------------------------------------------------------------
# The frame

func step(dt: float) -> void:
	var ms := now()
	_catch_up(ms - lag_margin)
	for id in ids:
		var f: Fighter = fighters[id]
		f.swing = maxf(0.0, f.swing - dt)
		f.shot = maxf(0.0, f.shot - dt)
	# A different fighter goes first each frame: nobody wins ties (a claim, a blow) by their id.
	_turn += 1
	var n := ids.size()
	for k in n:
		var f: Fighter = fighters[ids[(k + _turn) % n]]
		if f.owner != bus.me:
			continue
		if phase == "play":
			_move(f, dt)
			_actions(f)
		else:
			f.vel = Vector2.ZERO
			f.speed = 0.0
			f.y = world.height_v(f.pos)
		f.clear_input()
	if b_state == B.CARRIED:
		var c := carrier()
		if c != null:
			b_pos = c.pos
			tally["carry_ms"][c.team] += int(dt * 1000)
	_step_bolts(dt)
	for id in ids:
		fighters[id].record(ms)
	if is_host() and phase == "play":
		_referee(ms)


## What time alone changes, up to server time ms: the start, returns from a fall, the bucket landing.
func _catch_up(ms: int) -> void:
	if phase == "wait" and ms >= t0:
		phase = "play"
		_fx("go", {})
	if phase != "end":
		for id in ids:
			var f: Fighter = fighters[id]
			if f.down and ms >= f.back_at:
				_revive(f)
	if b_state == B.FLYING and ms >= b_land:
		b_state = B.DROPPED
		b_dropped = b_land
		b_since = b_land
		_fx("land", {"x": b_pos.x, "z": b_pos.y})


func _revive(f: Fighter) -> void:
	if f.next_cls != "":
		f.cls = f.next_cls
		f.next_cls = ""
	f.down = false
	f.hp = f.max_hp()
	f.stamina = 1.0
	f.spawn_i += 1
	if f.owner == bus.me:
		_place_at_spawn(f)
	_fx("back", {"f": f.id})


func _near_banner(f: Fighter) -> bool:
	if not rules["banner_rally"]:
		return false
	for id in ids:
		var g: Fighter = fighters[id]
		if g.cls == "alfiere" and g.team == f.team and not g.down:
			if g.pos.distance_squared_to(f.pos) <= pow(float(g.def()["aura"]), 2):
				return true
	return false


func carry_factor(f: Fighter) -> float:
	if not rules["carry_slow"]:
		return 1.0
	return 0.55 if f.mounted() else 0.75


func _move(f: Fighter, dt: float) -> void:
	if f.down:
		f.vel = Vector2.ZERO
		f.speed = 0.0
		return
	var d := f.def()
	var want := f.in_move.limit_length(1.0)
	if f.stagger > 0.0:
		f.stagger -= dt
		want = Vector2.ZERO
	var spd: float = d["speed"]
	var carrying := b_state == B.CARRIED and b_carrier == f.id
	if carrying:
		spd *= carry_factor(f)
	f.block = f.in_block and f.cls == "pavesaro" and rules["pavese_block"] and not carrying
	if f.block:
		spd *= 0.45
	f.sprint = false
	if rules["sprint"] and f.in_sprint and want.length() > 0.2 and f.stamina > 0.04 and not f.block:
		spd *= 1.25 if f.mounted() else 1.35
		f.stamina = maxf(0.0, f.stamina - dt * 0.26)
		f.sprint = true
	else:
		f.stamina = minf(1.0, f.stamina + dt * 0.16)
	if _near_banner(f):
		spd *= 1.1
	if rules["hills_slow"] and want.length() > 0.1:
		var s := world.slope(f.pos, want)
		spd *= clampf(1.0 - s * 1.1, 0.5, 1.12)
	if rules["rivers_slow"] and world.is_water(f.pos):
		spd *= 0.8 if f.mounted() else 0.6
	if f.mounted():
		if want.length() > 0.1:
			var target_h := want.angle()
			var diff := angle_difference(f.h, target_h)
			f.h += clampf(diff, -float(d["turn"]) * dt, float(d["turn"]) * dt)
			var target_speed := want.length() * spd * maxf(0.3, cos(clampf(diff, -PI * 0.5, PI * 0.5)))
			f.speed = move_toward(f.speed, target_speed, float(d["accel"]) * dt)
		else:
			f.speed = move_toward(f.speed, 0.0, float(d["accel"]) * 1.5 * dt)
		f.vel = f.facing() * f.speed
	else:
		f.vel = f.vel.move_toward(want * spd, float(d["accel"]) * dt)
		f.speed = f.vel.length()
		var face := f.h
		if f.in_face_set:
			face = f.in_face
		elif f.speed > 0.5:
			face = f.vel.angle()
		var diff2 := angle_difference(f.h, face)
		f.h += clampf(diff2, -float(d["turn"]) * dt, float(d["turn"]) * dt)
	var v := f.vel + f.kb
	f.kb = f.kb.move_toward(Vector2.ZERO, 30.0 * dt)
	var p := f.pos + v * dt
	var r := f.radius()
	for id in ids:
		var g: Fighter = fighters[id]
		if g == f or g.down:
			continue
		var dd := p - g.pos
		var rr := r + g.radius()
		var l2 := dd.length_squared()
		if l2 < rr * rr and l2 > 0.000001:
			var l := sqrt(l2)
			p = g.pos + dd / l * lerpf(l, rr, 0.5)
	p = world.resolve(p, r)
	if dt > 0.0:
		f.speed = minf(f.speed, p.distance_to(f.pos) / dt + 0.01) if f.mounted() else f.speed
	f.pos = p
	f.y = world.height_v(p)


func _actions(f: Fighter) -> void:
	if f.down:
		return
	var ms := now()
	var d := f.def()
	var carrying := b_state == B.CARRIED and b_carrier == f.id
	if f.in_attack and not f.block and f.stagger <= 0.0 and not (carrying and rules["carrier_unarmed"]):
		if ms - f.local_atk >= float(d["cooldown"]) * 1000.0:
			f.local_atk = ms
			if d["weapon"] == "bolt":
				_shoot(f)
			else:
				f.swing = 0.45
				bus.send("atk", {"f": f.id, "k": "m", "x": snappedf(f.pos.x, 0.01), "z": snappedf(f.pos.y, 0.01),
					"h": snappedf(f.h, 0.001), "v": snappedf(f.speed, 0.1)})
	if f.in_rally and f.cls == "alfiere" and rules["banner_rally"]:
		var last: int = _rally_local.get(f.id, -1000000)
		if ms - last >= float(d["rally_cd"]) * 1000.0:
			_rally_local[f.id] = ms
			bus.send("rally", {"f": f.id})
	if carrying and f.in_pass and rules["pass"]:
		_pass(f)
	elif carrying and f.in_drop and rules["drop"]:
		bus.send("drop", {"f": f.id, "n": b_n, "x": snappedf(f.pos.x, 0.01), "z": snappedf(f.pos.y, 0.01)})
	if wants_pickup(f):
		f.asked_n = b_n
		bus.claim("bucket:%d" % b_n, {"f": f.id})


## Would this fighter pick up the bucket now (touching it, allowed to)?
func wants_pickup(f: Fighter) -> bool:
	if phase != "play" or f.down or f.asked_n == b_n or not bucket_free():
		return false
	if now() < f.pick_block:
		return false
	if not may_carry(f):
		return false
	if attackers_only() and f.team == Defs.BOLOGNA and (b_state == B.WELL or not rules["defender_saves"]):
		return false
	return f.pos.distance_to(b_pos) <= Defs.PICKUP_RADIUS + f.radius()


func _shoot(f: Fighter) -> void:
	var d := f.def()
	var origin := Vector3(f.pos.x, f.y + 1.3, f.pos.y) + Vector3(cos(f.h), 0, sin(f.h)) * 0.6
	var dir := Vector3(cos(f.h), sin(f.in_aim_pitch), sin(f.h)).normalized()
	var t: Fighter = fighters.get(f.in_aim_id)
	if t != null and not t.down:
		var dist := origin.distance_to(Vector3(t.pos.x, t.y + 1.0, t.pos.y))
		var lead := t.vel * (dist / float(d["bolt_speed"]))
		var aim := Vector3(t.pos.x + lead.x, t.y + (1.5 if t.mounted() else 1.0), t.pos.y + lead.y)
		dir = (aim - origin).normalized()
		f.h = atan2(dir.z, dir.x)
	if f.in_aim_err != 0.0:
		dir = dir.rotated(Vector3.UP, f.in_aim_err)
	f.bolt_n += 1
	f.shot = 0.4
	bus.send("atk", {"f": f.id, "k": "b", "id": f.id * 1000 + f.bolt_n % 1000,
		"x": snappedf(origin.x, 0.01), "y": snappedf(origin.y, 0.01), "z": snappedf(origin.z, 0.01),
		"dx": snappedf(dir.x, 0.001), "dy": snappedf(dir.y, 0.001), "dz": snappedf(dir.z, 0.001)})


## The pass: to the ally most in front within reach (where it will be), else ten metres ahead.
func pass_target(f: Fighter) -> Vector2:
	var best: Fighter = null
	var best_s := INF
	for id in ids:
		var g: Fighter = fighters[id]
		if g == f or g.team != f.team or not may_carry(g):
			continue
		var to := g.pos - f.pos
		var dist := to.length()
		if dist > Defs.PASS_RANGE or dist < 1.5:
			continue
		var ang := absf(angle_difference(f.h, to.angle()))
		if ang > deg_to_rad(70):
			continue
		var s := dist * (1.0 + ang)
		if s < best_s:
			best_s = s
			best = g
	var target := f.pos + f.facing() * 10.0
	if best != null:
		var dist := best.pos.distance_to(f.pos)
		target = best.pos + best.vel * (dist / Defs.PASS_SPEED)
	return world.resolve(target, 0.3)


func _pass(f: Fighter) -> void:
	var t := pass_target(f)
	bus.send("pass", {"f": f.id, "n": b_n, "x": snappedf(f.pos.x, 0.01), "z": snappedf(f.pos.y, 0.01),
		"tx": snappedf(t.x, 0.01), "tz": snappedf(t.y, 0.01)})


func _step_bolts(dt: float) -> void:
	var ms := now()
	var keep := []
	for b in bolts:
		if b["stuck"]:
			b["life"] -= dt
			if b["life"] > 0.0:
				keep.append(b)
			continue
		var spd: float = b["speed"]
		var p0: Vector3 = b["p"]
		var p1: Vector3 = p0 + b["d"] * spd * dt
		b["dist"] += spd * dt
		if is_host() and b["live"]:
			_judge_bolt(b, p0, p1, ms)
		if not b["live"] and not b["stuck"]:
			continue
		var ground := world.height(p1.x, p1.z)
		if p1.y < ground:
			if rules["bolts_terrain"]:
				p1.y = ground
				b["stuck"] = true
				b["live"] = false
				b["life"] = 3.0
				_fx("thud", {"x": p1.x, "y": p1.y, "z": p1.z})
			else:
				p1.y = ground + 0.6
		if b["dist"] > b["range"]:
			b["d"] = (b["d"] + Vector3(0, -0.5, 0) * dt).normalized()
		if b["dist"] > b["range"] * 1.6:
			continue
		b["p"] = p1
		keep.append(b)
	bolts = keep


func _judge_bolt(b: Dictionary, p0: Vector3, p1: Vector3, ms: int) -> void:
	var shooter: Fighter = fighters.get(b["f"])
	var t_ms: int = ms - int(b["rewind"])
	var a2 := Vector2(p0.x, p0.z)
	var b2 := Vector2(p1.x, p1.z)
	var d2 := (b2 - a2)
	for id in ids:
		var g: Fighter = fighters[id]
		if g.down or g.id == b["f"]:
			continue
		if g.team == b["team"] and not rules["friendly_fire"]:
			continue
		var gp := g.pos_at(t_ms)
		# A planted pavese stops bolts coming at its face.
		if g.cls == "pavesaro" and g.block and rules["pavese_block"]:
			var fd := g.facing()
			var c := gp + fd * 0.7
			var side := fd.orthogonal() * 0.8
			if d2.dot(fd) < 0.0 and Geometry2D.segment_intersects_segment(a2, b2, c - side, c + side) != null:
				b["live"] = false
				bus.send("hit", {"v": g.id, "a": b["f"], "d": 0, "blk": 1, "b": b["id"], "x": snappedf(gp.x, 0.01), "z": snappedf(gp.y, 0.01)})
				return
		var q := Geometry2D.get_closest_point_to_segment(gp, a2, b2)
		if q.distance_to(gp) > g.radius() + 0.3:
			continue
		var t := 0.0 if d2.length() < 0.0001 else (q - a2).length() / d2.length()
		var by := lerpf(p0.y, p1.y, t)
		var gy := world.height_v(gp)
		if by < gy - 0.2 or by > gy + (2.8 if g.mounted() else 2.1):
			continue
		b["live"] = false
		var dmg := 0
		var blk := 0
		if shooter != null:
			var r := damage(shooter, g, "b", d2.normalized(), 0.0)
			dmg = r[0]
			blk = r[1]
		var kbv := d2.normalized() * (3.0 if rules["knockback"] else 0.0)
		bus.send("hit", {"v": g.id, "a": b["f"], "d": dmg, "blk": blk, "b": b["id"],
			"x": snappedf(gp.x, 0.01), "z": snappedf(gp.y, 0.01), "kx": snappedf(kbv.x, 0.01), "kz": snappedf(kbv.y, 0.01)})
		return


## The damage of a hit: [amount, blocked (0/1)]. dir: the blow's direction (attacker to victim).
func damage(att: Fighter, vic: Fighter, kind: String, dir: Vector2, spd: float) -> Array:
	var ad := att.def()
	var dmg := 0.0
	if kind == "b":
		dmg = float(ad["dmg"])
	else:
		dmg = float(ad.get("melee_dmg", ad["dmg"]))
		if att.mounted() and rules["charge"]:
			dmg += float(ad["charge"]) * clampf(spd / float(ad["speed"]), 0.0, 1.0)
	if rules["spear_vs_horse"] and att.cls == "fante" and vic.mounted() and kind == "m":
		dmg *= float(ad["vs_mounted"])
	var blk := 0
	if rules["pavese_block"] and vic.cls == "pavesaro" and vic.block:
		var ang := absf(angle_difference(vic.h, (-dir).angle()))
		if ang <= deg_to_rad(float(vic.def()["block_arc"])):
			blk = 1
			dmg = 0.0 if kind == "b" else dmg * 0.25
	if _near_banner(vic):
		dmg *= 0.8
	return [int(round(dmg)), blk]


# ---------------------------------------------------------------------------------------------
# The referee (the host only)

func _referee(ms: int) -> void:
	if b_state == B.CARRIED and _goal_sent != b_n:
		var c := carrier()
		if c != null and can_score(c.team):
			var g: Dictionary = world.goals[c.team]
			if c.pos.distance_to(g["pos"]) <= float(g["r"]):
				_goal_sent = b_n
				bus.send("goal", {"n": b_n, "f": c.id, "team": c.team})
	if b_state == B.DROPPED and rules["bucket_return"] and _ret_sent != b_n:
		if ms >= b_dropped + int(rules["return_time"]) * 1000:
			_ret_sent = b_n
			bus.send("ret", {"n": b_n})
	if t_end > 0 and ms >= t_end and not _end_sent:
		_end_sent = true
		bus.send("end", {"why": "time"})


func _judge_melee(f: Fighter, d: Dictionary, rewind: int, ts: int) -> void:
	var ms := ts - rewind
	var a := Vector2(float(d["x"]), float(d["z"]))
	var fh := float(d["h"])
	var fd := f.def()
	var reach := float(fd["reach"])
	var arc := deg_to_rad(float(fd["arc"]))
	var spd := minf(float(d.get("v", 0.0)), float(fd["speed"]) * 1.4)
	var cands := []
	for id in ids:
		var g: Fighter = fighters[id]
		if g == f or g.down:
			continue
		if g.team == f.team and not rules["friendly_fire"]:
			continue
		var gp := g.pos_at(ms)
		var dv := gp - a
		var dist := dv.length() - g.radius()
		if dist > reach:
			continue
		if dist > 0.6 and absf(angle_difference(fh, dv.angle())) > arc:
			continue
		cands.append([dist, g, gp])
	cands.sort_custom(func(x, y): return x[0] < y[0])
	var n := 2 if f.mounted() else 1
	for k in mini(n, cands.size()):
		var g: Fighter = cands[k][1]
		var gp: Vector2 = cands[k][2]
		var dir := (gp - a).normalized() if gp.distance_to(a) > 0.01 else Vector2(cos(fh), sin(fh))
		var r := damage(f, g, "m", dir, spd)
		var kbs := 0.0
		if rules["knockback"]:
			kbs = 6.0 + (6.0 if f.mounted() and spd > 5.0 else 0.0)
		var kbv := dir * kbs
		bus.send("hit", {"v": g.id, "a": f.id, "d": r[0], "blk": r[1], "x": snappedf(gp.x, 0.01), "z": snappedf(gp.y, 0.01),
			"kx": snappedf(kbv.x, 0.01), "kz": snappedf(kbv.y, 0.01)})


# ---------------------------------------------------------------------------------------------
# The events, applied in order by everyone

func apply(ev: Dictionary) -> void:
	var type: String = ev.get("type", "")
	var d: Dictionary = ev.get("data", {}) if typeof(ev.get("data")) == TYPE_DICTIONARY else {}
	var from: int = int(ev.get("from", 0))
	var ts: int = int(ev.get("ts", now()))
	var by_host := from == host
	_catch_up(ts)
	match type:
		"claim": _apply_claim(from, d, ts)
		"atk": _apply_atk(from, d, ts)
		"hit":
			if by_host:
				_apply_hit(d, ts)
		"heal":
			if by_host:
				for id in d.get("ids", []):
					var f: Fighter = fighters.get(int(id))
					if f != null and not f.down:
						f.hp = mini(f.max_hp(), f.hp + int(d.get("hp", 0)))
				_fx("heal", d)
		"rally": _apply_rally(from, d, ts)
		"pass": _apply_pass(from, d, ts)
		"drop": _apply_drop(from, d, ts)
		"ret":
			if by_host and int(d.get("n", -1)) == b_n and b_state == B.DROPPED:
				_to_well()
				tally["returns"] += 1
				_fx("return", {})
		"goal":
			if by_host:
				_apply_goal(d, ts)
		"end":
			if by_host and phase != "end":
				var w := -1
				if can_score(Defs.BOLOGNA):
					if score[0] != score[1]:
						w = 0 if score[0] > score[1] else 1
				else:
					w = Defs.BOLOGNA
				_finish(w, str(d.get("why", "time")), ts)
		"cls": _apply_cls(from, d)
		"enlist":
			if by_host:
				var f := add_fighter(d)
				if f.owner == bus.me:
					_place_at_spawn(f)
				_fx("enlist", {"f": f.id})
		"bot":
			if by_host:
				var f: Fighter = fighters.get(int(d.get("f", 0)))
				if f != null:
					f.owner = int(d.get("owner", host))
					f.bot = true
		"host":
			# A new referee: it also moves the computer's fighters from now on.
			host = int(d.get("id", host))
			for id in ids:
				var f: Fighter = fighters[id]
				if f.bot:
					f.owner = host
		"leave":
			# Someone left for good: their fighter goes on as a computer fighter, the host's.
			for id in ids:
				var f: Fighter = fighters[id]
				if f.owner == from and not f.bot:
					f.bot = true
					f.owner = host
					_fx("enlist", {"f": f.id})


func _apply_claim(from: int, d: Dictionary, ts: int) -> void:
	var res: String = str(d.get("res", ""))
	if not res.begins_with("bucket:"):
		return
	var n := int(res.substr(7))
	if n != b_n:
		return
	var inner: Dictionary = d.get("data", {}) if typeof(d.get("data")) == TYPE_DICTIONARY else {}
	var f: Fighter = fighters.get(int(inner.get("f", 0)))
	var ok := f != null and f.owner == from and phase == "play" and bucket_free() and may_carry(f)
	if ok and attackers_only() and f.team == Defs.BOLOGNA and (b_state == B.WELL or not rules["defender_saves"]):
		ok = false
	if not ok:
		# The resource is spent: the next claim is for the next generation.
		b_n += 1
		return
	if attackers_only() and f.team == Defs.BOLOGNA:
		# A defender who reaches the dropped bucket takes it straight back to its well.
		_to_well()
		tally["saves"] += 1
		f.st["pickups"] += 1
		_fx("saved", {"f": f.id})
		return
	b_state = B.CARRIED
	b_carrier = f.id
	b_pos = f.pos
	b_since = ts
	f.st["pickups"] += 1
	tally["pickups"][f.team] += 1
	_fx("pickup", {"f": f.id, "team": f.team})


func _apply_atk(from: int, d: Dictionary, ts: int) -> void:
	var f: Fighter = fighters.get(int(d.get("f", 0)))
	if f == null or f.down or f.owner != from or phase != "play":
		return
	var fd := f.def()
	var k: String = str(d.get("k", ""))
	if (k == "b") != (fd["weapon"] == "bolt"):
		return
	if b_state == B.CARRIED and b_carrier == f.id and rules["carrier_unarmed"]:
		return
	if ts - f.last_atk_ts < int(float(fd["cooldown"]) * 800.0):
		return
	f.last_atk_ts = ts
	var rewind := 0 if from == bus.me else Defs.REWIND_MS
	if k == "m":
		if f.owner != bus.me:
			f.swing = 0.45
		_fx("swing", {"f": f.id})
		if is_host():
			_judge_melee(f, d, rewind, ts)
	else:
		if f.owner != bus.me:
			f.shot = 0.4
		var dir := Vector3(float(d.get("dx", 1)), float(d.get("dy", 0)), float(d.get("dz", 0)))
		if dir.length() < 0.01:
			return
		tally["bolts"] += 1
		bolts.append({"id": int(d.get("id", 0)), "f": f.id, "team": f.team,
			"p": Vector3(float(d["x"]), float(d["y"]), float(d["z"])), "d": dir.normalized(),
			"speed": float(fd["bolt_speed"]), "range": float(fd["range"]), "dist": 0.0,
			"live": true, "stuck": false, "life": 0.0, "rewind": rewind})
		_fx("shoot", {"f": f.id})


func _apply_hit(d: Dictionary, ts: int) -> void:
	var bid := int(d.get("b", 0))
	if bid != 0:
		for b in bolts:
			if b["id"] == bid and not b["stuck"]:
				b["live"] = false
				b["dist"] = 1e9
	var v: Fighter = fighters.get(int(d.get("v", 0)))
	if v == null or v.down:
		return
	var a: Fighter = fighters.get(int(d.get("a", 0)))
	if int(d.get("blk", 0)) == 1 and int(d.get("d", 0)) == 0:
		tally["blocks"] += 1
		_fx("block", {"v": v.id, "a": d.get("a", 0)})
		return
	var dmg := maxi(0, int(d.get("d", 0)))
	v.hp -= dmg
	if a != null:
		a.st["hits"] += 1
		a.st["dmg"] += dmg
		tally["hits"][a.team] += 1
	if v.owner == bus.me:
		v.kb = Vector2(float(d.get("kx", 0)), float(d.get("kz", 0)))
		v.stagger = 0.3 if dmg > 0 else 0.1
	_fx("hit", {"v": v.id, "a": d.get("a", 0), "d": dmg, "blk": d.get("blk", 0)})
	if v.hp <= 0:
		_fall(v, a, d, ts)


func _fall(v: Fighter, a: Fighter, d: Dictionary, ts: int) -> void:
	v.hp = 0
	v.down = true
	v.down_at = ts
	v.vel = Vector2.ZERO
	v.speed = 0.0
	v.block = false
	if rules["respawn"]:
		var wait := int(rules["respawn_time"]) * 1000
		# Attacker waves: in the asymmetric modes the attackers (Modena) come back twice as fast.
		if rules["attacker_waves"] and attackers_only() and v.team == Defs.MODENA:
			wait /= 2
		v.back_at = ts + wait
	else:
		v.back_at = ts + 30000
	v.st["falls"] += 1
	tally["falls"][v.team] += 1
	if a != null:
		a.st["ko"] += 1
	var was_carrier := b_state == B.CARRIED and b_carrier == v.id
	_fx("fall", {"v": v.id, "a": a.id if a != null else 0, "carrier": was_carrier})
	if was_carrier:
		var p := Vector2(float(d.get("x", v.pos.x)), float(d.get("z", v.pos.y)))
		_drop_at(p, ts)
		tally["drops"][v.team] += 1
		_fx("drop", {"f": v.id, "fell": true})


func _drop_at(p: Vector2, ts: int) -> void:
	b_state = B.DROPPED
	b_pos = world.resolve(p, 0.3)
	b_dropped = ts
	b_since = ts
	b_carrier = 0
	b_n += 1


func _to_well() -> void:
	b_state = B.WELL
	b_pos = b_well
	b_carrier = 0
	b_n += 1
	b_since = now()


func _apply_rally(from: int, d: Dictionary, ts: int) -> void:
	var f: Fighter = fighters.get(int(d.get("f", 0)))
	if f == null or f.down or f.owner != from or f.cls != "alfiere" or not rules["banner_rally"] or phase != "play":
		return
	if ts - f.rally_ts < int(float(f.def()["rally_cd"]) * 800.0):
		return
	f.rally_ts = ts
	_fx("rally", {"f": f.id})
	if is_host():
		var heal := []
		for id in ids:
			var g: Fighter = fighters[id]
			if g.team == f.team and not g.down and g.pos.distance_to(f.pos) <= float(f.def()["aura"]):
				heal.append(g.id)
		if not heal.is_empty():
			bus.send("heal", {"ids": heal, "hp": int(f.def()["rally_heal"])})


func _apply_pass(from: int, d: Dictionary, ts: int) -> void:
	var f: Fighter = fighters.get(int(d.get("f", 0)))
	if f == null or f.owner != from or not rules["pass"] or b_state != B.CARRIED or b_carrier != f.id:
		return
	if int(d.get("n", -1)) != b_n:
		return
	var a := Vector2(float(d.get("x", f.pos.x)), float(d.get("z", f.pos.y)))
	var t := Vector2(float(d.get("tx", a.x)), float(d.get("tz", a.y)))
	if t.distance_to(a) > Defs.PASS_RANGE + 2.0:
		t = a + (t - a).normalized() * Defs.PASS_RANGE
	t = world.resolve(t, 0.3)
	b_state = B.FLYING
	b_since = ts
	b_from = a
	b_pos = t
	b_land = ts + int(a.distance_to(t) / Defs.PASS_SPEED * 1000.0) + 150
	b_carrier = 0
	b_n += 1
	f.pick_block = ts + 1200
	f.st["passes"] += 1
	tally["passes"][f.team] += 1
	_fx("pass", {"f": f.id, "x": t.x, "z": t.y})


func _apply_drop(from: int, d: Dictionary, ts: int) -> void:
	var f: Fighter = fighters.get(int(d.get("f", 0)))
	if f == null or f.owner != from or not rules["drop"] or b_state != B.CARRIED or b_carrier != f.id:
		return
	if int(d.get("n", -1)) != b_n:
		return
	_drop_at(Vector2(float(d.get("x", f.pos.x)), float(d.get("z", f.pos.y))), ts)
	f.pick_block = ts + 1500
	tally["drops"][f.team] += 1
	_fx("drop", {"f": f.id, "fell": false})


func _apply_goal(d: Dictionary, ts: int) -> void:
	if int(d.get("n", -1)) != b_n or b_state != B.CARRIED or b_carrier != int(d.get("f", 0)):
		return
	var f: Fighter = fighters.get(b_carrier)
	if f == null or not can_score(f.team) or phase != "play":
		return
	score[f.team] += 1
	f.st["goals"] += 1
	tally["goals"][f.team] += 1
	_to_well()
	_fx("goal", {"team": f.team, "f": f.id})
	if not rules["respawn"]:
		for id in ids:
			var g: Fighter = fighters[id]
			if g.down:
				g.back_at = mini(g.back_at, ts + 1500)
	if score[f.team] >= int(rules["score_limit"]):
		_finish(f.team, "score", ts)


func _apply_cls(from: int, d: Dictionary) -> void:
	var f: Fighter = fighters.get(int(d.get("f", 0)))
	var c: String = str(d.get("c", ""))
	if f == null or f.owner != from or not Rules.classes(rules).has(c):
		return
	if phase == "wait":
		f.cls = c
		f.hp = f.max_hp()
		f.next_cls = ""
	else:
		f.next_cls = c
	_fx("cls", {"f": f.id, "c": c})


func _finish(w: int, why: String, ts: int) -> void:
	phase = "end"
	winner = w
	end_reason = why
	end_ts = ts
	_fx("end", {"winner": w, "why": why})


## Seconds left in the match (or -1 with no time limit).
func time_left() -> float:
	if t_end <= 0:
		return -1.0
	return maxf(0.0, (t_end - now()) / 1000.0)
