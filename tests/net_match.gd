extends SceneTree
## Two players online, headless, through a real lilienstern-server (src/net): one opens a room,
## the other joins by its code, both pick a side, the host starts; computer players drive both
## sides' fighters for a short match. Then the two browsers' matches must agree on everything the
## events decide: the score, the bucket's state and generation, every fighter's hit points and
## falls, the tallies.
##   sh tools/godot.sh --headless -s tests/net_match.gd -- ws://127.0.0.1:8932/rt [seconds]

class Client:
	var rt: Realtime
	var bus: NetBus
	var sim: Sim
	var bots: Bots
	var name := ""
	var my_id := 0
	var started := {}


var clients := []
var url := ""


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	url = args[0] if args.size() > 0 else "ws://127.0.0.1:8932/rt"
	var secs := float(args[1]) if args.size() > 1 else 45.0
	var a := _client("Anna")
	a.rt.join("")
	if not _wait(func(): return a.rt.joined, 8.0):
		print("FAIL: could not open a room at ", url, " (", a.rt.error_code, ")")
		quit(1)
		return
	print("room ", a.rt.room, " opened by peer ", a.rt.you)
	var b := _client("Bruno")
	b.rt.join(a.rt.room)
	if not _wait(func(): return b.rt.joined and a.rt.peers.size() >= 2, 8.0):
		print("FAIL: the second player could not join")
		quit(1)
		return
	a.rt.send("pick", {"team": 0, "cls": "fante"})
	b.rt.send("pick", {"team": 1, "cls": "balestriere"})
	_pump(0.5)
	# The host starts, as src/net/online.gd does.
	var r := Rules.for_mode("classica", "secchia")
	r["team_size"] = 3
	r["time_limit"] = 1
	r["score_limit"] = 2
	r = Rules.sanitize(r)
	var humans := [{"owner": a.rt.you, "team": 0, "cls": "fante", "name": "Anna"}, {"owner": b.rt.you, "team": 1, "cls": "balestriere", "name": "Bruno"}]
	var specs := Roster.make(r, "secchia", humans, a.rt.you, 7)
	a.rt.send("start", {"mode": "secchia", "rules": r, "fighters": specs, "t0": a.rt.now() + 1500, "seed": 7, "host": a.rt.you})
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		_frame(1.0 / 30.0)
		OS.delay_msec(33)
		var ended := true
		for c in clients:
			if c.sim == null or c.sim.phase != "end":
				ended = false
		if ended:
			_pump(1.0)
			break
	quit(_compare())


func _client(n: String) -> Client:
	var c := Client.new()
	c.name = n
	c.rt = Realtime.new(url, {"game": "zappolino", "token": Realtime.random_token(), "name": n, "rate": 10,
		"cap": 8, "keep": 6000, "meta": {"v": 1, "mode": "secchia"}})
	c.bus = NetBus.new(c.rt)
	clients.append(c)
	return c


func _wait(cond: Callable, secs: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		_pump(0.0)
		if cond.call():
			return true
		OS.delay_msec(20)
	return false


func _pump(secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	while true:
		for c in clients:
			c.bus.poll(0.0)
			_events(c)
		if Time.get_ticks_msec() - t0 >= int(secs * 1000.0):
			break
		OS.delay_msec(20)


func _events(c: Client) -> void:
	while not c.bus._queue.is_empty():
		var ev: Dictionary = c.bus._queue.pop_front()
		if ev.get("type", "") == "start" and c.sim == null:
			var d: Dictionary = ev["data"]
			c.sim = Sim.new()
			c.sim.bus = c.bus
			c.sim.host = int(d["host"])
			c.bus.sim = c.sim
			c.sim.setup(World.load_map("campo"), d["rules"], d["mode"], d["fighters"], int(d["t0"]), int(d["seed"]))
			c.bots = Bots.new(c.sim, 1, int(d["seed"]) + c.rt.you)
			c.bots.all_mine = true
			for id in c.sim.ids:
				if c.sim.fighters[id].owner == c.rt.you and not c.sim.fighters[id].bot:
					c.my_id = id
			continue
		if c.sim != null:
			c.sim.apply(ev)


func _frame(dt: float) -> void:
	for c in clients:
		c.bus.poll(dt)
		_events(c)
		if c.sim == null:
			continue
		c.bots.think(dt)
		c.sim.lag_margin = 450
		c.sim.step(dt)
		_events(c)
		c.bus.publish_states(c.sim, c.my_id)


func _compare() -> int:
	var a: Client = clients[0]
	var b: Client = clients[1]
	if a.sim == null or b.sim == null:
		print("FAIL: a match did not start")
		return 1
	var bad := [0]
	var check := func(what: String, x, y) -> void:
		if x != y:
			print("MISMATCH %s: %s vs %s" % [what, str(x), str(y)])
			bad[0] += 1
	check.call("score", a.sim.score, b.sim.score)
	check.call("phase", a.sim.phase, b.sim.phase)
	check.call("winner", a.sim.winner, b.sim.winner)
	check.call("bucket generation", a.sim.b_n, b.sim.b_n)
	check.call("bucket state", a.sim.b_state, b.sim.b_state)
	check.call("carrier", a.sim.b_carrier, b.sim.b_carrier)
	for k in ["pickups", "passes", "drops", "returns", "goals", "falls", "hits", "blocks"]:
		check.call("tally " + k, a.sim.tally[k], b.sim.tally[k])
	for id in a.sim.ids:
		var fa: Fighter = a.sim.fighters[id]
		var fb: Fighter = b.sim.fighters[id]
		check.call("hp %d" % id, fa.hp, fb.hp)
		check.call("down %d" % id, fa.down, fb.down)
		check.call("falls %d" % id, fa.st["falls"], fb.st["falls"])
	# Positions: each side's view of the other's fighters is within interpolation of the truth.
	var worst := 0.0
	for id in a.sim.ids:
		var fa: Fighter = a.sim.fighters[id]
		var fb: Fighter = b.sim.fighters[id]
		if not fa.down and not fb.down:
			worst = maxf(worst, fa.pos.distance_to(fb.pos))
	print("score %s, phase %s, winner %d, bucket gen %d, pickups %s, falls %s, hits %s; worst position gap %.1f m" % [
		a.sim.score, a.sim.phase, a.sim.winner, a.sim.b_n, a.sim.tally["pickups"], a.sim.tally["falls"], a.sim.tally["hits"], worst])
	print("traffic A %s, B %s; rtt A %.0f ms" % [a.rt.traffic, b.rt.traffic, a.rt.rtt])
	if a.sim.tally["pickups"][0] + a.sim.tally["pickups"][1] == 0:
		print("FAIL: nobody picked the bucket up")
		bad[0] += 1
	print("PASS" if bad[0] == 0 else "FAIL: %d mismatches" % bad[0])
	return 0 if bad[0] == 0 else 1
