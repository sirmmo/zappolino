class_name NetBus
extends RefCounted
## The simulation's bus online: the room's ordered events, claims and clock (src/net/realtime.gd),
## and the states that carry where everyone is.
##
## The authority model (docs/NETWORK.md): each browser moves its own fighter and publishes where
## it is (8-12 times a second); the host's browser also moves the computer's fighters and is the
## referee: it judges attacks (looking back REWIND_MS for the others' positions), and announces
## hits, falls, returns, goals and the end as ordered events, which only count when they come from
## the host. Picking up the bucket is a claim the server gives to the first to ask.

const INTERP_MS := 110

var rt: Realtime
var sim = null
var online = null       # the lobby (src/net/online.gd), told about every event first
var me := 0
var host := 0
var _queue := []
var _state_t := 0.0


func _init(r: Realtime) -> void:
	rt = r


func now() -> int:
	return rt.now()


func is_host() -> bool:
	if sim != null:
		return rt.you == sim.host
	return rt.you == rt.host


func send(type: String, data: Dictionary) -> void:
	rt.send(type, data)


func claim(res: String, data: Dictionary) -> void:
	rt.claim(res, data)


## Reads the network, applies where the others are (interpolated INTERP_MS back).
func poll(dt: float) -> void:
	if sim != null:
		sim.lag_margin = 450
	rt.poll()
	me = rt.you
	host = rt.host
	_queue.append_array(rt.take_events())
	if sim != null:
		_place_remotes()


func flush() -> void:
	while not _queue.is_empty():
		var ev: Dictionary = _queue.pop_front()
		if online != null:
			online.on_event(ev)
		if sim != null:
			sim.quiet = int(ev.get("ts", 0)) < rt.now() - 3000
			sim.apply(ev)
			sim.quiet = false


func _place_remotes() -> void:
	var t := rt.now() - INTERP_MS
	var by_owner := {}
	for id in sim.ids:
		var f: Fighter = sim.fighters[id]
		if f.owner == rt.you:
			continue
		if not f.bot:
			by_owner[f.owner] = f
		var s = _sample(f, t)
		if s == null:
			continue
		f.pos = sim.world.resolve(Vector2(s[0], s[1]), 0.05)
		f.h = s[2]
		f.speed = s[3]
		f.block = (int(s[4]) & 1) != 0
		f.sprint = (int(s[4]) & 2) != 0
		f.y = sim.world.height_v(f.pos)
		f.vel = Vector2(cos(f.h), sin(f.h)) * f.speed


## A fighter's [x, z, h, v, flags] at server time t: its owner's own state, or an entry in the
## host's list of computer fighters; interpolated between the two states around t.
func _sample(f: Fighter, t: int):
	var b := rt.states(f.owner)
	if b.is_empty():
		return null
	var pts := []
	for e in b:
		var s: Dictionary = e[1]
		if not f.bot:
			if int(s.get("f", -1)) == f.id and s.has("x"):
				pts.append([int(e[0]), [float(s["x"]), float(s["y"]), float(s.get("h", 0)), float(s.get("v", 0)), int(s.get("k", 0))]])
		else:
			for bb in s.get("b", []):
				if int(bb[0]) == f.id:
					pts.append([int(e[0]), [bb[1] / 10.0, bb[2] / 10.0, bb[3] / 100.0, bb[4] / 10.0, int(bb[5])]])
					break
	if pts.is_empty():
		return null
	if t <= pts[0][0]:
		return pts[0][1]
	var last: Array = pts[-1]
	if t >= last[0]:
		var dt := minf(float(t - last[0]), 250.0) / 1000.0
		var s2: Array = last[1].duplicate()
		s2[0] += cos(s2[2]) * s2[3] * dt
		s2[1] += sin(s2[2]) * s2[3] * dt
		return s2
	for i in range(pts.size() - 1, 0, -1):
		if pts[i - 1][0] <= t:
			var a: Array = pts[i - 1][1]
			var c: Array = pts[i][1]
			var span := float(pts[i][0] - pts[i - 1][0])
			var k: float = 0.0 if span <= 0 else (t - pts[i - 1][0]) / span
			return [lerpf(a[0], c[0], k), lerpf(a[1], c[1], k), lerp_angle(a[2], c[2], k), c[3], c[4]]
	return pts[0][1]


## Publishes this browser's fighter and, for the host, the computer's fighters (compact).
func publish_states(s, my_id: int) -> void:
	var st := {}
	var f: Fighter = s.fighters.get(my_id)
	if f != null:
		st = {"f": f.id, "x": snappedf(f.pos.x, 0.01), "y": snappedf(f.pos.y, 0.01), "h": snappedf(f.h, 0.01),
			"v": snappedf(f.speed, 0.1), "k": (1 if f.block else 0) | (2 if f.sprint else 0)}
	var bots := []
	for id in s.ids:
		var g: Fighter = s.fighters[id]
		if g.bot and g.owner == rt.you:
			bots.append([g.id, int(round(g.pos.x * 10)), int(round(g.pos.y * 10)), int(round(wrapf(g.h, -PI, PI) * 100)),
				int(round(g.speed * 10)), (1 if g.block else 0) | (2 if g.sprint else 0)])
	if not bots.is_empty():
		st["b"] = bots
		# A state may be at most 512 bytes: with many computer fighters, send half of them in
		# turn (each is then updated five times a second instead of ten).
		if JSON.stringify(st).length() > 500:
			var half := int(rt.now() / 100) % 2
			var part := []
			for i in bots.size():
				if i % 2 == half:
					part.append(bots[i])
			st["b"] = part
	if not st.is_empty():
		rt.publish(st)
