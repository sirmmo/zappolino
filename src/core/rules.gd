class_name Rules
## The match rules: every gameplay feature is a toggle (or a number), each on its own, with presets.
## Online, the host's rules go in the room's meta and in the start event, so everyone plays by them.

## kind: "bool", "int" (min, max, step), "enum" (opts). group: for the settings screen.
const DEFS := [
	{"id": "team_size", "kind": "int", "def": 6, "min": 1, "max": 8, "step": 1, "group": "match"},
	{"id": "bots", "kind": "bool", "def": true, "group": "match"},
	{"id": "bot_level", "kind": "enum", "def": 1, "opts": ["easy", "normal", "hard"], "group": "match"},
	{"id": "time_limit", "kind": "int", "def": 8, "min": 0, "max": 20, "step": 1, "group": "match"},
	{"id": "score_limit", "kind": "int", "def": 3, "min": 1, "max": 9, "step": 1, "group": "match"},
	{"id": "historic_numbers", "kind": "bool", "def": true, "group": "match"},
	{"id": "attacker_waves", "kind": "bool", "def": true, "group": "match"},

	{"id": "carry_slow", "kind": "bool", "def": true, "group": "bucket"},
	{"id": "carrier_unarmed", "kind": "bool", "def": true, "group": "bucket"},
	{"id": "pass", "kind": "bool", "def": true, "group": "bucket"},
	{"id": "drop", "kind": "bool", "def": true, "group": "bucket"},
	{"id": "bucket_return", "kind": "bool", "def": true, "group": "bucket"},
	{"id": "return_time", "kind": "int", "def": 20, "min": 5, "max": 60, "step": 5, "group": "bucket"},
	{"id": "knight_carry", "kind": "bool", "def": false, "group": "bucket"},
	{"id": "carrier_marker", "kind": "bool", "def": true, "group": "bucket"},
	{"id": "defender_saves", "kind": "bool", "def": true, "group": "bucket"},

	{"id": "class_cavaliere", "kind": "bool", "def": true, "group": "classes"},
	{"id": "class_balestriere", "kind": "bool", "def": true, "group": "classes"},
	{"id": "class_pavesaro", "kind": "bool", "def": true, "group": "classes"},
	{"id": "class_fante", "kind": "bool", "def": true, "group": "classes"},
	{"id": "class_alfiere", "kind": "bool", "def": true, "group": "classes"},

	{"id": "respawn", "kind": "bool", "def": true, "group": "combat"},
	{"id": "respawn_time", "kind": "int", "def": 6, "min": 2, "max": 20, "step": 1, "group": "combat"},
	{"id": "friendly_fire", "kind": "bool", "def": false, "group": "combat"},
	{"id": "pavese_block", "kind": "bool", "def": true, "group": "combat"},
	{"id": "banner_rally", "kind": "bool", "def": true, "group": "combat"},
	{"id": "spear_vs_horse", "kind": "bool", "def": true, "group": "combat"},
	{"id": "charge", "kind": "bool", "def": true, "group": "combat"},
	{"id": "knockback", "kind": "bool", "def": true, "group": "combat"},
	{"id": "sprint", "kind": "bool", "def": true, "group": "combat"},

	{"id": "hills_slow", "kind": "bool", "def": true, "group": "land"},
	{"id": "rivers_slow", "kind": "bool", "def": true, "group": "land"},
	{"id": "bolts_terrain", "kind": "bool", "def": true, "group": "land"},
]

const PRESETS := {
	"classica": {},
	"arcade": {
		"respawn_time": 3, "return_time": 10, "time_limit": 6, "knight_carry": true,
		"hills_slow": false, "rivers_slow": false, "bolts_terrain": false, "score_limit": 5,
	},
	"storica": {
		"historic_numbers": true, "knight_carry": false, "carrier_marker": false,
		"friendly_fire": true, "respawn_time": 10, "time_limit": 10,
	},
	"mischia": {
		"class_cavaliere": false, "class_balestriere": false, "respawn_time": 4,
	},
	"caos": {
		"friendly_fire": true, "knight_carry": true, "respawn_time": 2, "return_time": 5,
		"carry_slow": false, "carrier_unarmed": false, "time_limit": 5, "score_limit": 9,
	},
}
const PRESET_ORDER := ["classica", "arcade", "storica", "mischia", "caos"]


static func def_of(id: String) -> Dictionary:
	for d in DEFS:
		if d["id"] == id:
			return d
	return {}


static func defaults() -> Dictionary:
	var r := {}
	for d in DEFS:
		r[d["id"]] = d["def"]
	return r


## The rules of a preset: the defaults, then the preset's own values.
static func preset(name: String) -> Dictionary:
	var r := defaults()
	var p: Dictionary = PRESETS.get(name, {})
	for k in p:
		r[k] = p[k]
	return r


## A preset's rules for a mode: the mode's own goal count unless the preset sets one.
static func for_mode(name: String, mode: String) -> Dictionary:
	var r := preset(name)
	var md: Dictionary = Defs.MODES.get(mode, Defs.MODES["secchia"])
	if not PRESETS.get(name, {}).has("score_limit"):
		r["score_limit"] = md["score"]
	# A mode's own proposals (the host may still change them).
	var own: Dictionary = md.get("rules", {})
	for k in own:
		if not PRESETS.get(name, {}).has(k):
			r[k] = own[k]
	return r


## Which preset these rules are, or "" when they are the host's own mix.
static func preset_of(r: Dictionary) -> String:
	var s := sanitize(r)
	for name in PRESET_ORDER:
		if preset(name) == s:
			return name
	return ""


## The preset these rules are for a mode (its own goal count allowed), or "".
static func preset_of_mode(r: Dictionary, mode: String) -> String:
	var s := sanitize(r)
	for name in PRESET_ORDER:
		if for_mode(name, mode) == s or preset(name) == s:
			return name
	return ""


## Fills in what is missing and clamps what is out of range (rules from the network or storage).
static func sanitize(src: Variant) -> Dictionary:
	var r := defaults()
	if typeof(src) != TYPE_DICTIONARY:
		return r
	for d in DEFS:
		var id: String = d["id"]
		if not src.has(id):
			continue
		var v: Variant = src[id]
		match d["kind"]:
			"bool":
				if typeof(v) == TYPE_BOOL:
					r[id] = v
				elif typeof(v) in [TYPE_INT, TYPE_FLOAT]:
					r[id] = v != 0
			"int":
				if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
					r[id] = clampi(int(v), int(d["min"]), int(d["max"]))
			"enum":
				if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
					r[id] = clampi(int(v), 0, d["opts"].size() - 1)
	# At least one class must be playable: the foot soldier stays if all were turned off.
	var any := false
	for c in Defs.CLASS_ORDER:
		if r["class_" + c]:
			any = true
	if not any:
		r["class_fante"] = true
	return r


## The classes these rules allow, in their usual order.
static func classes(r: Dictionary) -> Array:
	var out := []
	for c in Defs.CLASS_ORDER:
		if r.get("class_" + c, true):
			out.append(c)
	if out.is_empty():
		out.append("fante")
	return out


## Only the values that differ from the defaults (short, for the room's meta and the start event).
static func diff(r: Dictionary) -> Dictionary:
	var out := {}
	var d := defaults()
	for k in r:
		if d.has(k) and d[k] != r[k]:
			out[k] = r[k]
	return out


## The match's team sizes: [Bologna, Modena]. In the asymmetric modes with historic numbers,
## Modena is outnumbered (the sources agree Bologna's army was larger; see docs/HISTORY.md).
static func team_sizes(r: Dictionary, mode: String) -> Array:
	var n: int = r.get("team_size", 6)
	var sym: bool = Defs.MODES.get(mode, Defs.MODES["secchia"])["sym"]
	# Only at Zappolino itself was Bologna's army the larger; in the chase it had just been routed.
	if sym or mode != "zappolino" or not r.get("historic_numbers", true) or n < 2:
		return [n, n]
	# One more for Bologna: a token of its larger army (the real odds, several to one, would not
	# make a game; the bot simulation in tests/sim_bots.gd keeps the scenarios winnable).
	return [n + 1, n]
