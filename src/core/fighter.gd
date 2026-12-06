class_name Fighter
extends RefCounted
## One fighter. What everyone agrees on (hit points, falls, the class) comes from the ordered
## events; where it is comes from its owner (the player's own browser, or the host for a bot).

var id := 0
var team := 0
var cls := "fante"
var owner := 1          # the peer that moves it (a bot: the host)
var bot := false
var name := ""

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var h := 0.0            # heading: facing Vector2(cos h, sin h)
var y := 0.0
var speed := 0.0        # current ground speed

var hp := 100
var down := false
var down_at := 0
var back_at := 0
var next_cls := ""
var last_atk_ts := -1000000   # server ms of its last accepted attack (from the events)
var local_atk := -1000000.0   # owner's clock (ms), for its own cooldown
var rally_ts := -1000000
var bolt_n := 0

var block := false
var sprint := false
var stamina := 1.0
var stagger := 0.0
var kb := Vector2.ZERO
var swing := 0.0        # seconds left of the swing animation (view)
var shot := 0.0         # seconds left of the shooting animation (view)
var spawn_i := 0

# The owner's (or the bot's) wishes for this frame.
var in_move := Vector2.ZERO
var in_face := 0.0
var in_face_set := false
var in_sprint := false
var in_block := false
var in_attack := false
var in_pass := false
var in_drop := false
var in_rally := false
var in_aim_id := 0
var in_aim_pitch := 0.0
var in_aim_err := 0.0

var asked_n := -1       # the bucket generation this fighter already claimed
var pick_block := 0     # server ms before which it may not pick the bucket up again (it just let go)
var hist := []          # [[ms, x, z], ...] recent positions, for judging remote attacks

var st := {"hits": 0, "falls": 0, "ko": 0, "pickups": 0, "goals": 0, "passes": 0, "dmg": 0}


func def() -> Dictionary:
	return Defs.cls(cls)


func max_hp() -> int:
	return int(def()["hp"])


func radius() -> float:
	return float(def()["radius"])


func mounted() -> bool:
	return bool(def()["mounted"])


func facing() -> Vector2:
	return Vector2(cos(h), sin(h))


func alive() -> bool:
	return not down


func record(ms: int) -> void:
	hist.append([ms, pos.x, pos.y])
	while hist.size() > 2 and int(hist[1][0]) < ms - 1500:
		hist.pop_front()


## Where it was at server time ms (from the recent history; the current position if none).
func pos_at(ms: int) -> Vector2:
	if hist.is_empty():
		return pos
	if ms >= int(hist[-1][0]):
		return pos
	for k in range(hist.size() - 1, 0, -1):
		var a: Array = hist[k - 1]
		if int(a[0]) <= ms:
			var b: Array = hist[k]
			var span := float(int(b[0]) - int(a[0]))
			var t := 0.0 if span <= 0 else (ms - int(a[0])) / span
			return Vector2(lerpf(a[1], b[1], t), lerpf(a[2], b[2], t))
	return Vector2(hist[0][1], hist[0][2])


func clear_input() -> void:
	in_attack = false
	in_pass = false
	in_drop = false
	in_rally = false
