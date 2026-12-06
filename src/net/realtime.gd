class_name Realtime
extends RefCounted
## Realtime rooms, the Godot side: the same JSON protocol as Lilienstern's web/realtime/realtime.js
## (https://github.com/sirmmo/lilienstern, GPL-3.0-or-later; docs/REALTIME.md), over WebSocketPeer
## (in a browser, the browser's own WebSocket, so the page's origin is what the server checks).
## Presence, states (throttled, kept for interpolation), one ordered stream of events delivered
## exactly once, first-come claims, the server's clock, and reconnecting by itself.
##
##   var rt := Realtime.new("wss://lilienstern.fantasymaps.org/rt", {"game": "zappolino", "token": t, "name": n})
##   rt.join("")            # open a room; or rt.join("K7Q2M")
##   rt.poll()              # every frame; then read rt.take_events(), rt.peers, rt.sample(id)

signal welcome(w: Dictionary)
signal presence(p: Dictionary)
signal host_changed(id: int)
signal claimed(res: String, owner: int)
signal lost()
signal back()
signal failed(code: String, msg: String)

const FATAL := ["kicked", "ended", "replaced", "no-room", "full", "version"]
const BUFFER_MS := 1500
const EXTRAPOLATE := 250

var url := ""
var game := ""
var token := ""
var name := ""
var color := ""
var rate := 10.0
var opts := {}
var ws: WebSocketPeer
var peers := {}           # id -> {id, name, color, on, s}
var claims := {}          # res -> owner
var you := 0
var host := 0
var room := ""
var meta := {}
var seq := 0
var connected := false
var joined := false       # a welcome came at least once
var left := false
var rtt := -1.0
var traffic := {"in": 0, "out": 0, "msgs_in": 0, "msgs_out": 0}
var error_code := ""

var _events := []         # waiting to be taken, in order
var _outbox := []
var _waiting := {}        # res -> data (claims not yet answered)
var _latest = null
var _sent := 0.0
var _pongs := []
var _offset := 0.0
var _have_offset := false
var _ping_t := 0.0
var _burst := 0
var _retry := 0
var _retry_at := -1.0
var _was_open := false
var _buf := {}            # id -> [[ts, s], ...]
var _base := 0.0


func _init(u: String, o: Dictionary) -> void:
	url = u
	opts = o
	game = o.get("game", "")
	token = o.get("token", random_token())
	name = o.get("name", "")
	color = o.get("color", "")
	rate = float(o.get("rate", 10))
	_base = Time.get_unix_time_from_system() * 1000.0 - Time.get_ticks_msec()


static func random_token() -> String:
	var a := "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789"
	var r := RandomNumberGenerator.new()
	r.randomize()
	var s := ""
	for i in 24:
		s += a[r.randi() % a.length()]
	return s


## The local clock, in ms since 1970 (monotonic).
func clock() -> float:
	return _base + Time.get_ticks_msec()


## The server's clock, in ms.
func now() -> int:
	return int(clock() + _offset)


# ---- the room

func join(code: String = "") -> void:
	code = code.strip_edges().to_upper()
	if code != room or not joined:
		_reset()
	room = code
	left = false
	error_code = ""
	_connect()


func leave() -> void:
	left = true
	_raw({"t": "leave"})
	if ws != null:
		ws.close()
	ws = null
	connected = false


func _reset() -> void:
	peers = {}
	claims = {}
	_buf = {}
	_events = []
	seq = 0
	you = 0
	host = 0
	joined = false


# ---- sending

func publish(s: Dictionary) -> void:
	_latest = s
	if peers.has(you):
		peers[you]["s"] = s


func claim(res: String, data: Dictionary = {}) -> void:
	if connected and claims.get(res, 0) == you and you != 0:
		return
	if _waiting.has(res):
		return
	_waiting[res] = data
	if connected:
		_raw({"t": "claim", "res": res, "data": data})


func release(res: String) -> void:
	_send({"t": "release", "res": res})


func send(type: String, data: Variant) -> void:
	_send({"t": "ev", "type": type, "data": data})


func set_room_meta(m: Dictionary) -> void:
	_send({"t": "meta", "meta": m})


func rename(n: String, c: String = "") -> void:
	name = n
	if c != "":
		color = c
	_send({"t": "peer", "name": name, "color": color})


func kick(id: int) -> void:
	_send({"t": "kick", "id": id})


func _send(m: Dictionary) -> void:
	if not connected or not _raw(m):
		_outbox.append(m)


func _raw(m: Dictionary) -> bool:
	if ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	var text := JSON.stringify(m)
	ws.send_text(text)
	traffic["out"] += text.length()
	traffic["msgs_out"] += 1
	return true


# ---- the connection

func _connect() -> void:
	ws = WebSocketPeer.new()
	ws.inbound_buffer_size = 1 << 20
	ws.outbound_buffer_size = 1 << 18
	ws.max_queued_packets = 4096
	var err := ws.connect_to_url(url)
	_was_open = false
	if err != OK:
		ws = null
		_closed()


func _hello() -> void:
	var m := {"t": "hello", "v": 1, "game": game, "room": room, "token": token, "name": name, "color": color, "have": seq}
	if room == "":
		for k in ["meta", "cap", "keep"]:
			if opts.has(k):
				m[k] = opts[k]
	_raw(m)
	_burst = 5
	_ping_t = 0.0


## Call every frame: reads what came, sends what is due, reconnects.
func poll() -> void:
	var t := clock()
	if ws == null:
		if not left and _retry_at > 0.0 and t >= _retry_at:
			_retry_at = -1.0
			_connect()
		return
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not _was_open:
			_was_open = true
			_hello()
		while ws.get_available_packet_count() > 0:
			var pkt := ws.get_packet()
			if ws.was_string_packet():
				_message(pkt.get_string_from_utf8())
		# Pings: a burst of five at connecting, then every 3 s.
		_ping_t -= 1.0
		if _burst > 0 and _ping_t <= 0.0:
			_burst -= 1
			_ping_t = 7.0
			_raw({"t": "ping", "c": clock()})
		if t - _sent >= 1000.0 / rate and _latest != null and connected:
			if _raw({"t": "state", "s": _latest}):
				_latest = null
				_sent = t
		if connected and t - _last_ping > 3000.0:
			_last_ping = t
			_raw({"t": "ping", "c": clock()})
	elif st == WebSocketPeer.STATE_CLOSED:
		ws = null
		_closed()

var _last_ping := 0.0


func _closed() -> void:
	var was := connected
	connected = false
	if left:
		return
	if not joined and error_code != "":
		return
	if not joined and _retry >= 3:
		error_code = "net"
		failed.emit("net", "Could not reach the server.")
		left = true
		return
	if was:
		lost.emit()
	var wait := minf(10000.0, 500.0 * pow(2.0, _retry)) * randf_range(0.75, 1.25)
	_retry += 1
	_retry_at = clock() + wait


func _message(text: String) -> void:
	traffic["in"] += text.length()
	traffic["msgs_in"] += 1
	var m: Variant = JSON.parse_string(text)
	if typeof(m) != TYPE_DICTIONARY:
		return
	match str(m.get("t", "")):
		"welcome": _welcome(m)
		"state": _state(m)
		"ev": _event(m)
		"presence":
			var id := int(m["id"])
			var old: Dictionary = peers.get(id, {})
			var p := {"id": id, "name": m.get("name", ""), "color": m.get("color", ""), "on": m.get("on", true), "s": old.get("s")}
			peers[id] = p
			presence.emit(p)
		"claimed":
			var res := str(m.get("res", ""))
			var owner := int(m.get("owner", 0))
			if owner == you:
				claims[res] = owner
			_waiting.erase(res)
			claimed.emit(res, owner)
		"pong": _pong(m)
		"err": _err(m)


func _welcome(w: Dictionary) -> void:
	var was_back := joined
	room = str(w["room"])
	you = int(w["you"])
	host = int(w["host"])
	meta = w.get("meta", {}) if typeof(w.get("meta")) == TYPE_DICTIONARY else {}
	connected = true
	joined = true
	_retry = 0
	if not _have_offset:
		_offset = float(w["now"]) - clock()
		_have_offset = true
	peers = {}
	for p in w.get("peers", []):
		peers[int(p["id"])] = {"id": int(p["id"]), "name": p.get("name", ""), "color": p.get("color", ""), "on": p.get("on", true), "s": p.get("s")}
	claims = {}
	var cl: Dictionary = w.get("claims", {})
	for r in cl:
		claims[r] = int(cl[r])
	if int(w.get("first", 1)) > seq + 1:
		_events.append({"type": "gap", "from": 0, "seq": 0, "ts": int(w["now"]), "data": {"first": w["first"], "have": seq}})
		seq = int(w["first"]) - 1
	for e in w.get("events", []):
		if int(e["seq"]) > seq:
			seq = int(e["seq"])
			_events.append(e)
	for res in _waiting.keys():
		if claims.has(res):
			_waiting.erase(res)
		else:
			_raw({"t": "claim", "res": res, "data": _waiting[res]})
	var ob := _outbox
	_outbox = []
	for m in ob:
		_raw(m)
	if was_back:
		back.emit()
	welcome.emit(w)


func _event(e: Dictionary) -> void:
	var s := int(e.get("seq", 0))
	if s <= seq:
		return
	seq = s
	var d: Variant = e.get("data", {})
	var from := int(e.get("from", 0))
	match str(e.get("type", "")):
		"leave":
			peers.erase(from)
			_buf.erase(from)
			presence.emit({"id": from, "on": false, "gone": true, "name": d.get("name", "") if typeof(d) == TYPE_DICTIONARY else ""})
		"join":
			if not peers.has(from) and typeof(d) == TYPE_DICTIONARY:
				peers[from] = {"id": from, "name": d.get("name", ""), "color": d.get("color", ""), "on": true, "s": null}
		"host":
			host = int(d.get("id", host))
			host_changed.emit(host)
		"claim":
			claims[str(d.get("res", ""))] = from
			_waiting.erase(str(d.get("res", "")))
		"release":
			claims.erase(str(d.get("res", "")))
		"meta":
			if typeof(d) == TYPE_DICTIONARY:
				meta = d
	_events.append(e)


## The events since the last call, in order (each exactly once).
func take_events() -> Array:
	var out := _events
	_events = []
	return out


func _state(m: Dictionary) -> void:
	var id := int(m["id"])
	if not peers.has(id):
		peers[id] = {"id": id, "name": "", "color": "", "on": true, "s": null}
	peers[id]["s"] = m["s"]
	var b: Array = _buf.get(id, [])
	var ts := int(m.get("ts", now()))
	if not b.is_empty() and ts < int(b[-1][0]):
		b.clear()
	b.append([ts, m["s"]])
	while b.size() > 64 or (b.size() > 2 and int(b[1][0]) < ts - BUFFER_MS):
		b.pop_front()
	_buf[id] = b


## The raw states received from a peer, oldest first: [[server ms, state], ...].
func states(id: int) -> Array:
	return _buf.get(id, [])


func _pong(m: Dictionary) -> void:
	var t := clock()
	var r := t - float(m.get("c", t))
	if r < 0.0 or not m.has("s"):
		return
	_pongs.append([r, float(m["s"]) - (float(m["c"]) + r * 0.5)])
	if _pongs.size() > 20:
		_pongs.pop_front()
	var best := _pongs.duplicate()
	best.sort_custom(func(a, b): return a[0] < b[0])
	best = best.slice(0, 3)
	var off := 0.0
	for p in best:
		off += p[1]
	_offset = off / best.size()
	_have_offset = true
	rtt = best[0][0]


func _err(m: Dictionary) -> void:
	var code := str(m.get("code", ""))
	var re := str(m.get("re", ""))
	if re == "claim":
		_waiting.erase(str(m.get("res", "")))
	var refused := re == "hello" and not connected
	if (refused and FATAL.has(code)) or code in ["kicked", "ended", "replaced"]:
		left = true
		connected = false
		error_code = code
		if ws != null:
			ws.close()
		ws = null
	failed.emit(code, str(m.get("msg", "")))
