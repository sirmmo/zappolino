class_name Bots
extends RefCounted
## The computer fighters: they fill the empty places, so one can play alone. Each thinks a few
## times a second (what to do: take the bucket, carry it home, hunt the carrier, guard the well,
## escort, fight) and steers every frame. Run by whoever moves them: offline this browser, online
## the room's host. They use only what a player could see: positions, the bucket, the score.

const NAMES := ["Gherardo", "Ugolino", "Bertoldo", "Guido", "Taddeo", "Rambaldo", "Alberico", "Tommasino",
	"Bonifacio", "Lapo", "Folco", "Manfredo", "Ottone", "Pellegrino", "Rinaldo", "Zanino", "Giacomino",
	"Bettino", "Nanni", "Guidotto", "Alberto", "Corrado", "Dondo", "Filippo", "Gerardino", "Lambertino"]

var sim: Sim
var level := 1
var brain := {}
var rng := RandomNumberGenerator.new()
var all_mine := false     # also drive this side's human fighters (tests)
var wave_until := 0        # attackers (asymmetric modes): until when the current wave pushes (ms)
var wave_last := 0


func _init(s: Sim, lvl: int = 1, seed_in: int = 7) -> void:
	sim = s
	level = lvl
	rng.seed = seed_in


func _b(f: Fighter) -> Dictionary:
	if not brain.has(f.id):
		brain[f.id] = {"next": 0.0, "goal": f.pos, "target": 0, "stuck": 0.0, "last": f.pos,
			"side": 1.0 if f.id % 2 == 0 else -1.0, "dodge": 0.0, "dodge_dir": Vector2.ZERO,
			"path": [], "path_goal": Vector2(INF, INF), "path_t": 0.0, "role": "", "aim": 0}
	return brain[f.id]


func think(dt: float) -> void:
	if sim.phase != "play":
		return
	_waves()
	for id in sim.ids:
		var f: Fighter = sim.fighters[id]
		if not (f.bot or all_mine) or f.owner != sim.bus.me or f.down:
			continue
		var b := _b(f)
		b["next"] -= dt
		if b["next"] <= 0.0:
			b["next"] = [0.45, 0.28, 0.18][level] + rng.randf() * 0.1
			_decide(f, b)
		_steer(f, b, dt)


# ---- deciding

## Where Modena's attackers gather before a push (asymmetric modes).
func _staging() -> Vector2:
	var home: Vector2 = sim.world.spawns[Defs.MODENA][0] if not sim.world.spawns[Defs.MODENA].is_empty() else _goal(Defs.MODENA)
	return home.lerp(sim.b_well, 0.55)


## Attackers go in waves: they gather, then push together for a while.
func _waves() -> void:
	if not sim.attackers_only():
		return
	var ms := sim.now()
	if ms < wave_until:
		return
	var st := _staging()
	var alive := 0
	var ready := 0
	for id in sim.ids:
		var g: Fighter = sim.fighters[id]
		if g.team != Defs.MODENA or g.down:
			continue
		alive += 1
		if g.pos.distance_to(st) < 22.0 or g.pos.distance_to(sim.b_well) < st.distance_to(sim.b_well):
			ready += 1
	if alive > 0 and (ready >= maxi(2, int(ceil(alive * 0.65))) or ms - wave_last > 30000):
		wave_until = ms + 22000
		wave_last = ms


func _pushing() -> bool:
	return sim.now() < wave_until

func _enemies(f: Fighter) -> Array:
	var out := []
	for id in sim.ids:
		var g: Fighter = sim.fighters[id]
		if g.team != f.team and not g.down:
			out.append(g)
	return out


func _allies(f: Fighter) -> Array:
	var out := []
	for id in sim.ids:
		var g: Fighter = sim.fighters[id]
		if g.team == f.team and not g.down and g != f:
			out.append(g)
	return out


func _nearest(p: Vector2, list: Array) -> Fighter:
	var best: Fighter = null
	var bd := INF
	for g in list:
		var d := p.distance_squared_to(g.pos)
		if d < bd:
			bd = d
			best = g
	return best


## Is f among the k of its team nearest to point p (those able to carry, if carry)?
func _among_nearest(f: Fighter, p: Vector2, k: int, carry: bool) -> bool:
	var mine := f.pos.distance_to(p)
	var closer := 0
	for g in _allies(f):
		if carry and not sim.may_carry(g):
			continue
		if g.pos.distance_to(p) < mine:
			closer += 1
	return closer < k


## Its place among its team's living fighters, by id (to share out duties steadily).
func _rank_in_team(f: Fighter) -> int:
	var k := 0
	for id in sim.ids:
		var g: Fighter = sim.fighters[id]
		if g == f:
			return k
		if g.team == f.team and not g.down and not g.mounted():
			k += 1
	return k


func _goal(team: int) -> Vector2:
	return sim.world.goals[team]["pos"]


func _decide(f: Fighter, b: Dictionary) -> void:
	var enemies := _enemies(f)
	var c := sim.carrier()
	var defending := sim.attackers_only() and f.team == Defs.BOLOGNA
	var role := "fight"
	var goal := f.pos
	var target: Fighter = null
	var bucket := sim.b_pos
	var my_carrier := c != null and c.team == f.team
	if c == f:
		role = "carry"
		goal = _goal(f.team)
	elif c != null and c.team != f.team:
		role = "hunt"
		target = c
		var lead := c.vel * clampf(f.pos.distance_to(c.pos) / maxf(1.0, float(f.def()["speed"])), 0.0, 1.5)
		goal = c.pos + lead
		# One of the far ones cuts the carrier off on the way home.
		if not _among_nearest(f, c.pos, 4, false):
			role = "cutoff"
			goal = c.pos.lerp(_goal(c.team), 0.55)
	elif my_carrier:
		role = "escort"
		var threat := _nearest(c.pos, enemies)
		if threat != null and threat.pos.distance_to(c.pos) < 16.0:
			target = threat
			goal = threat.pos
		else:
			var ahead := (_goal(f.team) - c.pos).normalized()
			goal = c.pos + ahead * 6.0 + ahead.orthogonal() * float(b["side"]) * 4.0
	elif sim.bucket_free() or sim.b_state == Sim.B.FLYING:
		if defending:
			if sim.b_state == Sim.B.WELL:
				# A few guard the well; the rest hold a line out in front of it.
				var toward: Vector2 = (_staging() - sim.b_well).normalized()
				if _rank_in_team(f) < 3 and not f.mounted():
					role = "guard"
					var ang := float(f.id) * 2.39996
					goal = sim.b_well + Vector2(cos(ang), sin(ang)) * (5.0 + float(f.id % 3) * 3.0)
				else:
					role = "line"
					var spread := float((f.id * 7) % 5 - 2) * 7.0
					goal = sim.b_well + toward * (22.0 if not f.mounted() else 36.0) + toward.orthogonal() * spread
				var intruder := _nearest(sim.b_well, enemies)
				if intruder != null and intruder.pos.distance_to(sim.b_well) < 16.0 and _among_nearest(f, intruder.pos, 3, false):
					target = intruder
					goal = intruder.pos
					role = "fight"
			else:
				role = "save" if _among_nearest(f, bucket, 2, true) and sim.may_carry(f) else "fight"
				goal = bucket
		elif sim.attackers_only() and not _pushing() and sim.b_state == Sim.B.WELL:
			role = "gather"
			var st := _staging()
			goal = st + Vector2(cos(f.id * 2.4), sin(f.id * 2.4)) * 6.0
		elif sim.may_carry(f) and _among_nearest(f, bucket, 3 if level > 0 else 2, true):
			role = "fetch"
			goal = bucket
		else:
			role = "support"
			var from_home := (bucket - _goal(f.team)).normalized()
			goal = bucket - from_home * (8.0 + float(f.id % 4) * 3.0) + from_home.orthogonal() * float(b["side"]) * 6.0
	# A fighter (not the carrier) picks someone to fight on the way, if near.
	if role != "carry":
		var near := _nearest(f.pos, enemies)
		var engage := 30.0 if f.def()["weapon"] == "bolt" else (14.0 if f.mounted() else 9.0)
		if role == "gather":
			engage *= 0.6
		if target == null and near != null and near.pos.distance_to(f.pos) < engage:
			target = near
			if role in ["support", "guard", "fight", "line", "gather"]:
				goal = near.pos
	if f.cls == "alfiere" and role in ["support", "fight", "guard"]:
		var allies := _allies(f)
		if not allies.is_empty():
			var centre := Vector2.ZERO
			for g in allies:
				centre += g.pos
			goal = centre / allies.size()
	b["role"] = role
	b["goal"] = goal
	b["target"] = target.id if target != null else 0


# ---- steering, every frame

func _steer(f: Fighter, b: Dictionary, dt: float) -> void:
	var goal: Vector2 = b["goal"]
	var target: Fighter = sim.fighters.get(b["target"])
	if target != null and target.down:
		target = null
	var role: String = b["role"]
	var d := f.def()
	var want := Vector2.ZERO
	var to_goal := goal - f.pos
	var dist_goal := to_goal.length()
	f.in_face_set = false
	f.in_aim_id = 0
	var c := sim.carrier()
	if role == "carry":
		want = _route(f, b, goal)
		var threat := _nearest(f.pos, _enemies(f))
		if threat != null:
			var td := threat.pos.distance_to(f.pos)
			if td < 7.0:
				var away := (f.pos - threat.pos).normalized()
				want = (want + away * 0.6).normalized()
				f.in_sprint = true
				# Pass to an ally nearer home, if one is free and in front.
				if td < 3.5 and sim.rules["pass"] and level > 0 and rng.randf() < 0.08:
					var pt := sim.pass_target(f)
					var home := _goal(f.team)
					if pt.distance_to(home) < f.pos.distance_to(home) - 3.0:
						f.in_pass = true
	elif target != null and role != "fetch" and role != "save":
		var to := target.pos - f.pos
		var dist := to.length()
		f.in_face_set = true
		f.in_face = to.angle()
		if d["weapon"] == "bolt":
			if dist < 7.0:
				want = -to.normalized()
				f.in_sprint = true
			elif dist > 32.0:
				want = _route(f, b, target.pos)
			else:
				want = Vector2.ZERO
				var ya := f.y + 1.3
				var yb := target.y + 1.0
				if not sim.rules["bolts_terrain"] or sim.world.line_of_sight(f.pos, ya, target.pos, yb):
					f.in_aim_id = target.id if rng.randf() < [0.55, 0.8, 0.95][level] else 0
					f.in_aim_err = rng.randfn(0.0, [0.09, 0.05, 0.025][level])
					f.in_attack = true
				else:
					want = to.normalized().orthogonal() * float(b["side"])
		else:
			var reach := float(d["reach"]) + target.radius()
			if f.mounted():
				# Charge through: aim past the target, strike when close.
				want = _route(f, b, target.pos + to.normalized() * 6.0)
				f.in_sprint = dist < 20.0
				if dist < reach + 0.8:
					f.in_attack = true
			else:
				if dist > reach * 0.8:
					want = _route(f, b, target.pos + target.vel * 0.3)
					f.in_sprint = target == c or dist > 6.0
				else:
					want = to.normalized().orthogonal() * float(b["side"]) * 0.3
				if dist < reach and absf(angle_difference(f.h, to.angle())) < 0.6:
					f.in_attack = rng.randf() < [0.35, 0.6, 0.85][level]
	else:
		if dist_goal > 1.2:
			want = _route(f, b, goal)
			f.in_sprint = role in ["fetch", "hunt", "save", "cutoff"] and dist_goal > 5.0
	if f.cls == "pavesaro" and sim.rules["pavese_block"] and role != "carry":
		# Face the nearest crossbowman with the pavese planted, unless someone is at hand.
		var xb: Fighter = null
		var xd := 36.0
		for g in _enemies(f):
			if g.cls == "balestriere" and g.pos.distance_to(f.pos) < xd:
				xd = g.pos.distance_to(f.pos)
				xb = g
		var close := target != null and target.pos.distance_to(f.pos) < 5.0
		if xb != null and xd > 6.0 and not close:
			f.in_block = true
			f.in_face_set = true
			f.in_face = (xb.pos - f.pos).angle()
			want = want * 0.4
	if f.cls == "alfiere" and sim.rules["banner_rally"]:
		var hurt := 0
		for g in _allies(f):
			if g.pos.distance_to(f.pos) < float(d["aura"]) and g.hp < g.max_hp() * 0.6:
				hurt += 1
		if hurt >= 2 or (f.hp < f.max_hp() * 0.5 and hurt >= 1):
			f.in_rally = true
	# Unstuck: barely moving while wanting to: a short dodge sideways.
	if b["dodge"] > 0.0:
		b["dodge"] -= dt
		want = b["dodge_dir"]
	elif want.length() > 0.5:
		if f.speed < 0.6:
			b["stuck"] += dt
			if b["stuck"] > 0.7:
				b["stuck"] = 0.0
				b["dodge"] = 0.6 + rng.randf() * 0.5
				b["dodge_dir"] = want.rotated(PI * 0.5 * (1.0 if rng.randf() < 0.5 else -1.0)).normalized()
				b["path"] = []
		else:
			b["stuck"] = 0.0
	f.in_move = want.limit_length(1.0)


## The direction toward p: straight, or by the map's waypoints when a wall is in the way.
func _route(f: Fighter, b: Dictionary, p: Vector2) -> Vector2:
	var aim := p
	if not sim.world.waypoints.is_empty():
		b["path_t"] -= 0.0
		if b["path_goal"].distance_to(p) > 6.0 or b["path"].is_empty():
			b["path"] = sim.world.path(f.pos, p)
			b["path_goal"] = p
		var path: Array = b["path"]
		while path.size() > 1 and f.pos.distance_to(path[0]) < 3.0:
			path.pop_front()
		if not path.is_empty():
			aim = path[0] if path.size() > 1 else p
	var dir := (aim - f.pos)
	if dir.length() < 0.01:
		return Vector2.ZERO
	dir = dir.normalized()
	# Feel ahead for houses and walls: turn aside until the way is clear.
	var r := f.radius()
	for k in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var dd: Vector2 = dir.rotated(k * float(b["side"]))
		var probe := f.pos + dd * (2.5 + r)
		if sim.world.clear(probe, r):
			return dd
	return dir
