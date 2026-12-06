class_name Online
extends Node
## Online play: a room on Lilienstern's realtime server. Open one (a code and a link to share) or
## join by code; everyone picks a side and a fighter; the host chooses the mode and the rules
## (the room's meta: shown to everyone in the lobby) and starts. The start event carries the
## rules, the roster (people, then computer fighters to fill the places) and the clock time the
## match begins; every browser builds the same match from it. People who come during a match take
## a computer fighter's place; people who leave are replaced by one.

const SERVER := "wss://lilienstern.fantasymaps.org/rt"
const GAME_ID := "zappolino"

var app
var rt: Realtime
var bus: NetBus
var picks := {}         # peer -> {team, cls}
var status := ""
var in_lobby := false
var started := {}       # the current match's start event data
var code_edit: LineEdit
var name_edit: LineEdit
var _autostart := 0


func _init(a) -> void:
	app = a


func server_url() -> String:
	return str(app.params.get("rt", SERVER))


func _token() -> String:
	if OS.has_feature("web"):
		var t: Variant = JavaScriptBridge.eval("(function(){try{var k='zappolino.token';var t=sessionStorage.getItem(k);if(!t){t=Math.random().toString(36).slice(2)+Math.random().toString(36).slice(2);t=t.replace(/[^a-zA-Z0-9]/g,'').slice(0,24);sessionStorage.setItem(k,t)}return t}catch(e){return ''}})()", true)
		if typeof(t) == TYPE_STRING and String(t).length() >= 8:
			return t
	return Realtime.random_token()


func lobby_mode() -> String:
	if rt == null or not in_lobby:
		return ""
	return str(rt.meta.get("mode", "secchia"))


func is_host() -> bool:
	return rt != null and rt.you != 0 and rt.you == rt.host


# ---------------------------------------------------------------------------------------------
# Screens

## The online screen: a name, open a room, or join one (code given: join it at once).
func open(code: String) -> void:
	_autostart = int(app.params.get("autostart", "0"))
	if code != "" or app.params.get("online", "") == "create":
		if app.params.has("name"):
			app.set_opt("name", app.params["name"])
		_connect(code)
		return
	var v: VBoxContainer = app._screen(520)
	v.add_child(UI.title(I18n.t("online"), 32))
	v.add_child(UI.label(I18n.t("on_name"), 16))
	name_edit = LineEdit.new()
	name_edit.text = app.opt("name", "")
	name_edit.max_length = 20
	name_edit.text_changed.connect(func(t): app.set_opt("name", t.strip_edges()))
	v.add_child(name_edit)
	v.add_child(UI.button(I18n.t("on_create"), func(): _connect(""), 20))
	v.add_child(HSeparator.new())
	v.add_child(UI.label(I18n.t("on_code"), 16))
	var row := HBoxContainer.new()
	code_edit = LineEdit.new()
	code_edit.max_length = 8
	code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_edit.text_submitted.connect(func(t): _connect(t))
	row.add_child(code_edit)
	row.add_child(UI.button(I18n.t("on_join"), func(): _connect(code_edit.text)))
	v.add_child(row)
	if status != "":
		var st := UI.label(status, 15, UI.RED)
		st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(st)
	v.add_child(UI.button(I18n.t("back"), func():
		leave()
		app.show_title()))


func _my_name() -> String:
	var n: String = app.opt("name", "")
	if n == "":
		n = Bots.NAMES[randi() % Bots.NAMES.size()]
		app.set_opt("name", n)
	return n


func _connect(code: String) -> void:
	leave()
	status = I18n.t("on_connecting")
	var meta := {"v": 1, "mode": app.solo["mode"], "rules": Rules.diff(app.rules), "preset": app.preset}
	rt = Realtime.new(server_url(), {"game": GAME_ID, "token": _token(), "name": _my_name(), "color": "",
		"rate": 10, "cap": 16, "keep": 6000, "meta": meta})
	rt.failed.connect(_on_failed)
	rt.lost.connect(func(): status = I18n.t("on_lost"))
	rt.back.connect(func(): status = "")
	rt.welcome.connect(func(_w): status = "")
	bus = NetBus.new(rt)
	bus.online = self
	picks = {}
	started = {}
	in_lobby = true
	rt.join(code)
	_show_lobby()


func _on_failed(code: String, msg: String) -> void:
	match code:
		"no-room": status = I18n.t("on_noroom")
		"full": status = I18n.t("on_full")
		"net": status = I18n.t("on_net")
		_: status = I18n.t("on_err", [msg if msg != "" else code])
	if not rt.joined or rt.left:
		in_lobby = false
		rt = null
		bus = null
		open("")


func leave() -> void:
	if rt != null:
		rt.leave()
	rt = null
	bus = null
	in_lobby = false
	started = {}


func back_to_lobby() -> void:
	if rt == null:
		app.show_title()
		return
	in_lobby = true
	if bus != null:
		bus.sim = null
	_show_lobby()


func _process(_dt: float) -> void:
	if rt == null:
		return
	var playing: bool = app.game != null and app.game.online
	if not playing:
		bus.poll(0.0)
		bus.flush()
		if in_lobby:
			_lobby_tick()


var _lobby_sig := ""


func _lobby_tick() -> void:
	# Redraw the lobby when something it shows changed.
	var sig := "%s|%s|%d|%d|%s|%s|%s" % [rt.room, status, rt.you, rt.host, str(rt.peers.keys()), str(picks), str(rt.meta)]
	if sig != _lobby_sig:
		_lobby_sig = sig
		_show_lobby()
	if _autostart > 0 and is_host() and rt.peers.size() >= _autostart and _all_picked():
		_autostart = 0
		start_match()


func _all_picked() -> bool:
	for id in rt.peers:
		if not picks.has(id):
			return false
	return true


func _link() -> String:
	var base := "https://ingmmo.com/zappolino/"
	if OS.has_feature("web"):
		var b: Variant = JavaScriptBridge.eval("location.origin + location.pathname", true)
		if typeof(b) == TYPE_STRING:
			base = b
	var extra := ""
	if app.params.has("rt"):
		extra = "&rt=" + str(app.params["rt"]).uri_encode()
	return base + "?room=" + rt.room + extra


func _show_lobby() -> void:
	if app.game != null and app.game.online:
		return
	var v: VBoxContainer = app._screen(620)
	if rt == null:
		return
	v.add_child(UI.title(I18n.t("on_room", [rt.room if rt.room != "" else "…"]), 32))
	if status != "":
		v.add_child(UI.label(status, 15, UI.RED))
	if not rt.joined:
		return
	var link := LineEdit.new()
	link.text = _link()
	link.editable = false
	v.add_child(link)
	v.add_child(UI.button(I18n.t("on_link"), func():
		DisplayServer.clipboard_set(_link())
		status = I18n.t("on_copied")
		_show_lobby(), 16))
	# My side and fighter.
	var mine: Dictionary = picks.get(rt.you, {"team": app.solo["team"], "cls": app.solo["cls"]})
	if not picks.has(rt.you):
		_pick(int(mine["team"]), str(mine["cls"]))
	v.add_child(UI.label(I18n.t("team"), 18, UI.RED, UI.title_font))
	var trow := HBoxContainer.new()
	for t in 2:
		var tb := Button.new()
		tb.text = " " + I18n.team_name(t)
		tb.icon = Models.arms_tex(t)
		tb.toggle_mode = true
		tb.button_pressed = int(mine["team"]) == t
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func(): _pick(t, str(mine["cls"])))
		trow.add_child(tb)
	v.add_child(trow)
	var rules := _room_rules()
	var cg := HFlowContainer.new()
	cg.add_theme_constant_override("h_separation", 6)
	cg.add_theme_constant_override("v_separation", 6)
	for c in Rules.classes(rules):
		var cb := Button.new()
		cb.text = I18n.cls_name(c)
		cb.toggle_mode = true
		cb.button_pressed = str(mine["cls"]) == c
		cb.pressed.connect(func(): _pick(int(mine["team"]), c))
		cg.add_child(cb)
	v.add_child(cg)
	# Who is in.
	v.add_child(HSeparator.new())
	v.add_child(UI.label(I18n.t("on_players"), 18, UI.RED, UI.title_font))
	for id in rt.peers:
		var p: Dictionary = rt.peers[id]
		var pk: Dictionary = picks.get(id, {})
		var line := "%s%s — %s, %s" % [p.get("name", "?"), " (" + I18n.t("on_host") + ")" if id == rt.host else "",
			I18n.team_name(int(pk.get("team", 0))) if not pk.is_empty() else "…", I18n.cls_name(str(pk.get("cls", "fante"))) if not pk.is_empty() else ""]
		var l := UI.label(line, 16, Defs.TEAM_UI[int(pk.get("team", 0))].darkened(0.35) if not pk.is_empty() else UI.INK)
		v.add_child(l)
	# The host's rules.
	v.add_child(HSeparator.new())
	v.add_child(UI.label(I18n.t("on_settings"), 18, UI.RED, UI.title_font))
	var mode := lobby_mode()
	var ml := UI.label(I18n.t("mode") + ": " + I18n.t("mode_" + mode), 16)
	v.add_child(ml)
	var pr := Rules.preset_of_mode(rules, mode)
	v.add_child(UI.label(I18n.t("preset") + ": " + I18n.t("preset_" + (pr if pr != "" else "custom")), 16))
	var diff := Rules.diff(rules)
	if not diff.is_empty():
		var parts := []
		for k in diff:
			var d := Rules.def_of(k)
			var val: String = (I18n.t("on") if diff[k] else I18n.t("off")) if d["kind"] == "bool" else str(diff[k])
			parts.append(I18n.t("r_" + k) + ": " + val)
		var dl := UI.label(" · ".join(parts), 14, Color(UI.INK, 0.8))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(dl)
	if is_host():
		var mrow := HFlowContainer.new()
		for m in Defs.MODE_ORDER:
			var mb := Button.new()
			mb.text = I18n.t("mode_" + m)
			mb.toggle_mode = true
			mb.button_pressed = mode == m
			mb.pressed.connect(func():
				app.solo["mode"] = m
				if app.preset != "":
					app.rules = Rules.for_mode(app.preset, m)
				_push_meta())
			mrow.add_child(mb)
		v.add_child(mrow)
		v.add_child(UI.button(I18n.t("rules") + "…", func():
			app.show_rules(func():
				_push_meta()
				_show_lobby()), 16))
		v.add_child(UI.button(I18n.t("on_start"), start_match, 22))
	else:
		v.add_child(UI.button(I18n.t("rules") + "…", func(): app.show_rules(_show_lobby, true, rules), 16))
		v.add_child(UI.label(I18n.t("on_wait_host"), 15, Color(UI.INK, 0.8)))
	v.add_child(UI.button(I18n.t("on_leave"), func():
		leave()
		app.show_title(), 15))


func _room_rules() -> Dictionary:
	var r := Rules.defaults()
	var m: Dictionary = rt.meta if rt != null else {}
	var diff: Variant = m.get("rules", {})
	if typeof(diff) == TYPE_DICTIONARY:
		for k in diff:
			r[k] = diff[k]
	return Rules.sanitize(r)


func _push_meta() -> void:
	if not is_host():
		return
	rt.set_room_meta({"v": 1, "mode": app.solo["mode"], "rules": Rules.diff(app.rules), "preset": app.preset})


func _pick(team: int, cls: String) -> void:
	app.solo["team"] = team
	app.solo["cls"] = cls
	rt.send("pick", {"team": team, "cls": cls})


## The host starts: the roster from the picks, computer fighters for the rest.
func start_match() -> void:
	if not is_host():
		return
	var rules := _room_rules()
	var mode := lobby_mode()
	var humans := []
	var ids := rt.peers.keys()
	ids.sort()
	for id in ids:
		var pk: Dictionary = picks.get(id, {"team": 0, "cls": "fante"})
		humans.append({"owner": id, "team": pk["team"], "cls": pk["cls"], "name": rt.peers[id].get("name", "")})
	var seed_v := randi()
	var specs := Roster.make(rules, mode, humans, rt.you, seed_v)
	rt.send("start", {"mode": mode, "rules": rules, "fighters": specs, "t0": rt.now() + 4000, "seed": seed_v, "host": rt.you, "n": randi() % 100000})


# ---------------------------------------------------------------------------------------------
# Events (each exactly once, in order, before the match sees them)

func on_event(ev: Dictionary) -> void:
	var type: String = str(ev.get("type", ""))
	var d: Variant = ev.get("data", {})
	var from := int(ev.get("from", 0))
	match type:
		"pick":
			if typeof(d) == TYPE_DICTIONARY:
				picks[from] = {"team": clampi(int(d.get("team", 0)), 0, 1), "cls": str(d.get("cls", "fante"))}
		"start":
			if from != rt.host and from != int(d.get("host", -1)):
				return
			started = d
			in_lobby = false
			bus.sim = null
			app.start_online_match(bus, d)
			# The sim now exists: the events after this one go to it.
		"join":
			_enlist(from)
		"gap":
			pass


## A person comes during a match: the host gives them a computer fighter's place.
func _enlist(peer: int) -> void:
	if started.is_empty() or bus == null or bus.sim == null or not is_host() or peer == rt.you:
		return
	var sim: Sim = bus.sim
	if sim.phase == "end":
		return
	for id in sim.ids:
		var f: Fighter = sim.fighters[id]
		if f.owner == peer and not f.bot:
			return
	var pk: Dictionary = picks.get(peer, {})
	var counts := [0, 0]
	for id in sim.ids:
		if not sim.fighters[id].bot:
			counts[sim.fighters[id].team] += 1
	var team := int(pk.get("team", 0 if counts[0] <= counts[1] else 1))
	var slot: Fighter = null
	for id in sim.ids:
		var f: Fighter = sim.fighters[id]
		if f.bot and f.team == team:
			slot = f
			break
	var spec := {"team": team, "cls": str(pk.get("cls", "fante")), "owner": peer, "bot": false, "name": rt.peers.get(peer, {}).get("name", "")}
	spec["id"] = slot.id if slot != null else (sim.ids.max() + 1)
	rt.send("enlist", spec)


func hook_state() -> Dictionary:
	if rt == null:
		return {}
	return {"room": rt.room, "you": rt.you, "host": rt.host, "peers": rt.peers.size(), "connected": rt.connected, "status": status,
		"rtt": rt.rtt, "traffic": rt.traffic, "lobby": in_lobby}
