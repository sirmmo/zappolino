class_name Figure
extends Node3D
## A fighter's body, made here: a chunky low-poly figure (big head, short legs, like a painted
## toy soldier) in the commune's livery: parti-coloured hose, a surcoat with the arms on the
## chest, a helmet for its class. Animated in code: walking, running, striking, shooting,
## planting the pavise, carrying the bucket, falling over (and getting up), riding.

const SKIN := Color(0.93, 0.74, 0.58)
const BOOT := Color(0.24, 0.17, 0.12)

var team := 0
var cls := ""
var hips: Node3D
var torso: Node3D
var head: Node3D
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var hand_r: Node3D
var hand_l: Node3D
var phase := 0.0
var fall_t := 0.0
var swing_t := 0.0
var _variant := 0


func build(t: int, c: String, variant: int) -> void:
	team = t
	cls = c
	_variant = variant
	var main: Color = Defs.TEAM_MAIN[t]
	var second: Color = Defs.TEAM_SECOND[t]
	hips = Node3D.new()
	hips.position = Vector3(0, 0.62, 0)
	add_child(hips)
	# Legs: parti-coloured hose, one leg each colour, as liveries were worn.
	leg_l = _limb(Vector3(-0.11, 0, 0), Vector3(0.17, 0.6, 0.19), main.darkened(0.05), BOOT, Vector3(0, -0.3, 0))
	leg_r = _limb(Vector3(0.11, 0, 0), Vector3(0.17, 0.6, 0.19), second, BOOT, Vector3(0, -0.3, 0))
	hips.add_child(leg_l)
	hips.add_child(leg_r)
	torso = Node3D.new()
	hips.add_child(torso)
	var body := Node3D.new()
	body.add_child(Models.box(Vector3(0.48, 0.52, 0.30), main, Vector3(0, 0.27, 0)))
	body.add_child(Models.box(Vector3(0.50, 0.08, 0.32), Models.WOOD.darkened(0.3), Vector3(0, 0.05, 0)))
	# The skirt of the surcoat, a little wider.
	body.add_child(Models.box(Vector3(0.52, 0.16, 0.33), main.darkened(0.08), Vector3(0, -0.03, 0)))
	var chest := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.40, 0.44)
	chest.mesh = q
	chest.material_override = Models.arms_mat(t)
	chest.position = Vector3(0, 0.29, 0.152)
	body.add_child(chest)
	var back := chest.duplicate()
	back.position = Vector3(0, 0.29, -0.152)
	back.rotation.y = PI
	body.add_child(back)
	torso.add_child(Models.bake(body))
	arm_l = _limb(Vector3(-0.31, 0.47, 0), Vector3(0.13, 0.44, 0.14), second, SKIN, Vector3(0, -0.2, 0))
	arm_r = _limb(Vector3(0.31, 0.47, 0), Vector3(0.13, 0.44, 0.14), main.lightened(0.05) if t == Defs.MODENA else second, SKIN, Vector3(0, -0.2, 0))
	torso.add_child(arm_l)
	torso.add_child(arm_r)
	hand_r = Node3D.new()
	hand_r.position = Vector3(0, -0.42, 0.02)
	arm_r.add_child(hand_r)
	hand_l = Node3D.new()
	hand_l.position = Vector3(0, -0.42, 0.02)
	arm_l.add_child(hand_l)
	head = Node3D.new()
	head.position = Vector3(0, 0.56, 0)
	torso.add_child(head)
	var hn := Node3D.new()
	hn.add_child(Models.box(Vector3(0.40, 0.38, 0.36), SKIN, Vector3(0, 0.2, 0)))
	for s in [-1, 1]:
		hn.add_child(Models.box(Vector3(0.06, 0.07, 0.02), Color(0.1, 0.07, 0.05), Vector3(s * 0.085, 0.22, 0.181)))
	hn.add_child(Models.box(Vector3(0.05, 0.08, 0.05), SKIN.darkened(0.1), Vector3(0, 0.16, 0.19)))
	# A moustache or a beard, for some.
	if variant % 3 == 1:
		hn.add_child(Models.box(Vector3(0.2, 0.04, 0.02), Color(0.35, 0.22, 0.12), Vector3(0, 0.11, 0.185)))
	elif variant % 3 == 2:
		hn.add_child(Models.box(Vector3(0.34, 0.12, 0.05), Color(0.30, 0.20, 0.12), Vector3(0, 0.04, 0.17)))
	var helm: Node3D
	match cls:
		"cavaliere":
			helm = _great_helm(t)
		"alfiere":
			helm = _cap(second)
		"balestriere":
			helm = _kettle(Color(0.45, 0.44, 0.42))
		"pavesaro":
			helm = _kettle(Color(0.58, 0.58, 0.62), true)
		_:
			helm = _kettle(Color(0.55, 0.56, 0.6))
	hn.add_child(helm)
	head.add_child(Models.bake(hn))


func _limb(at: Vector3, size: Vector3, c: Color, end_c: Color, centre: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	var n := Node3D.new()
	n.add_child(Models.box(size, c, centre))
	n.add_child(Models.box(Vector3(size.x + 0.02, 0.12, size.z + 0.04), end_c, Vector3(0, centre.y * 2.0 + 0.04, 0.02)))
	pivot.add_child(Models.bake(n))
	return pivot


func _kettle(c: Color, deep: bool = false) -> Node3D:
	var n := Node3D.new()
	n.add_child(Models.cyl(0.33, 0.34, 0.035, c, Vector3(0, 0.30, 0), 12))
	n.add_child(Models.cyl(0.17, 0.25, 0.20 if not deep else 0.24, c, Vector3(0, 0.42, 0), 12))
	n.add_child(Models.cyl(0.08, 0.17, 0.06, c.lightened(0.1), Vector3(0, 0.54, 0), 12))
	return n


func _great_helm(t: int) -> Node3D:
	var n := Node3D.new()
	var steel := Color(0.70, 0.71, 0.74)
	n.add_child(Models.box(Vector3(0.44, 0.42, 0.40), steel, Vector3(0, 0.22, 0)))
	n.add_child(Models.box(Vector3(0.36, 0.035, 0.02), Color(0.08, 0.08, 0.1), Vector3(0, 0.25, 0.205)))
	n.add_child(Models.box(Vector3(0.03, 0.16, 0.02), Color(0.3, 0.3, 0.33), Vector3(0, 0.14, 0.205)))
	n.add_child(Models.cyl(0.08, 0.22, 0.08, steel.lightened(0.05), Vector3(0, 0.47, 0), 8))
	n.add_child(Models.box(Vector3(0.05, 0.16, 0.34), Defs.TEAM_SECOND[t], Vector3(0, 0.59, 0)))
	n.add_child(Models.box(Vector3(0.055, 0.07, 0.26), Defs.TEAM_MAIN[t], Vector3(0, 0.69, 0)))
	return n


func _cap(c: Color) -> Node3D:
	var n := Node3D.new()
	n.add_child(Models.box(Vector3(0.43, 0.14, 0.39), c, Vector3(0, 0.40, 0)))
	n.add_child(Models.box(Vector3(0.36, 0.08, 0.32), c.darkened(0.15), Vector3(0, 0.50, -0.02)))
	n.add_child(Models.box(Vector3(0.04, 0.26, 0.03), Color(0.96, 0.94, 0.86), Vector3(0.17, 0.58, -0.08), Vector3(0, 0, -0.4)))
	return n


## Poses the body for this frame. state: idle, walk, run, strike, thrust, shoot, block, carry,
## down, ride; spd: ground speed; t: seconds into a strike or shot (counting down).
func pose(state: String, spd: float, dt: float, t: float = 0.0) -> void:
	phase += dt * clampf(spd * 2.6, 3.0, 16.0)
	var sw := sin(phase)
	var bob := absf(cos(phase))
	var leg_amp := 0.0
	var arm_amp := 0.0
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	hips.position = Vector3(0, 0.62, 0)
	torso.rotation = Vector3.ZERO
	head.rotation = Vector3.ZERO
	arm_l.rotation = Vector3(0, 0, 0.12)
	arm_r.rotation = Vector3(0, 0, -0.12)
	leg_l.rotation = Vector3.ZERO
	leg_r.rotation = Vector3.ZERO
	if state != "down":
		fall_t = 0.0
	match state:
		"idle":
			var br := sin(phase * 0.4) * 0.02
			torso.rotation.x = br
			arm_l.rotation.x = br
			arm_r.rotation.x = -br
		"walk", "run", "carry":
			leg_amp = 0.55 if state != "run" else 0.85
			arm_amp = 0.45 if state != "run" else 0.8
			if spd < 0.3:
				leg_amp = 0.0
				arm_amp = 0.0
			leg_l.rotation.x = sw * leg_amp
			leg_r.rotation.x = -sw * leg_amp
			hips.position.y = 0.62 + bob * (0.03 if state != "run" else 0.06)
			torso.rotation.x = 0.08 if state == "run" else 0.0
			if state == "carry":
				arm_l.rotation = Vector3(-1.1, 0, 0.25)
				arm_r.rotation = Vector3(-1.1, 0, -0.25)
			else:
				arm_l.rotation.x = -sw * arm_amp
				arm_r.rotation.x = sw * arm_amp
		"strike":
			# A blow from above: up, then down and through (t counts down from 0.45).
			var k := clampf(1.0 - t / 0.45, 0.0, 1.0)
			var a := -2.6 + k * 3.3 if k > 0.25 else -2.6 * (k / 0.25)
			arm_r.rotation = Vector3(a, 0, -0.2)
			torso.rotation.y = (k - 0.5) * -0.6
			torso.rotation.x = k * 0.15
		"thrust":
			var k2 := clampf(1.0 - t / 0.45, 0.0, 1.0)
			var reach := sin(k2 * PI)
			arm_r.rotation = Vector3(-1.45, 0, -0.1)
			arm_l.rotation = Vector3(-1.3, 0, 0.3)
			torso.position = Vector3(0, 0, reach * 0.18)
			torso.rotation.x = reach * 0.2
			leg_l.rotation.x = -reach * 0.4
			leg_r.rotation.x = reach * 0.3
		"shoot":
			var k3 := clampf(t / 0.4, 0.0, 1.0)
			arm_r.rotation = Vector3(-1.5 + k3 * 0.25, 0, -0.05)
			arm_l.rotation = Vector3(-1.5 + k3 * 0.25, 0, 0.35)
			torso.rotation.x = -k3 * 0.12
		"aim":
			arm_r.rotation = Vector3(-1.5, 0, -0.05)
			arm_l.rotation = Vector3(-1.5, 0, 0.35)
		"block":
			arm_l.rotation = Vector3(-1.35, 0.3, 0.2)
			torso.rotation.x = 0.12
			leg_l.rotation.x = -0.35
			leg_r.rotation.x = 0.3
			hips.position.y = 0.56
		"down":
			# Over backwards, legs up: comic, not hurt. Then a little wobble on the ground.
			fall_t += dt
			var k4 := clampf(fall_t / 0.35, 0.0, 1.0)
			rotation.x = -k4 * PI * 0.5
			position = Vector3(0, 0.12 * k4, -0.6 * k4)
			leg_l.rotation.x = -0.5 * k4
			leg_r.rotation.x = -0.9 * k4
			arm_l.rotation = Vector3(-2.6 * k4, 0, 0.5)
			arm_r.rotation = Vector3(-2.3 * k4, 0, -0.6)
			head.rotation.z = sin(fall_t * 6.0) * 0.1
		"ride":
			leg_l.rotation = Vector3(-1.35, 0, 0.35)
			leg_r.rotation = Vector3(-1.35, 0, -0.35)
			hips.position.y = 0.62 + bob * 0.05
			arm_l.rotation = Vector3(-0.7, 0, 0.1)
			arm_r.rotation = Vector3(-0.35 + sw * 0.05, 0, -0.15)
		"ride_strike":
			leg_l.rotation = Vector3(-1.35, 0, 0.35)
			leg_r.rotation = Vector3(-1.35, 0, -0.35)
			var k5 := clampf(1.0 - t / 0.45, 0.0, 1.0)
			arm_r.rotation = Vector3(-1.4 + sin(k5 * PI) * -0.3, 0, -0.1)
			torso.rotation.x = sin(k5 * PI) * 0.25
			arm_l.rotation = Vector3(-0.7, 0, 0.1)
