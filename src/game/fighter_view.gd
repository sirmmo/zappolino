class_name FighterView
extends Node3D
## How a fighter looks: a figure made in code (src/game/figure.gd) in the commune's livery, with
## its class's arms (spear, crossbow, pavise, standard, lance) and, for knights, Kenney's horse
## (CC0) in a caparison. No blood: a blow makes a flash and a puff, a fall a tumble and stars.


static var _scenes := {}

var fid := 0
var team := 0
var cls := ""
var body: Node3D
var figure: Figure
var cap: Node3D
var horse: Node3D
var horse_anim: AnimationPlayer
var weapon: Node3D
var shield: Node3D
var marker: MeshInstance3D
var stars: Node3D
var hp_bar: MeshInstance3D
var hp_back: MeshInstance3D
var name_label: Label3D
var carry_point: Node3D
var yaw := 0.0
var flash := 0.0
var shown_pos := Vector3.ZERO
var is_me := false


static func scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return _scenes[path]


func setup(f: Fighter, me: bool) -> void:
	fid = f.id
	is_me = me
	team = f.team
	name = "F%d" % f.id
	_build(f)
	marker = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.42, 0.52)
	marker.mesh = q
	var mm := StandardMaterial3D.new()
	mm.albedo_texture = Models.arms_tex(team)
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mm.no_depth_test = true
	mm.render_priority = 1
	marker.material_override = mm
	add_child(marker)
	marker.visible = not me
	hp_back = _bar(Color(0.1, 0.08, 0.06, 0.8), 1.0)
	hp_bar = _bar(Defs.TEAM_UI[team].lightened(0.2), 0.98)
	name_label = Label3D.new()
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.font_size = 40
	name_label.pixel_size = 0.012
	name_label.outline_size = 10
	name_label.no_depth_test = true
	name_label.visible = false
	add_child(name_label)
	stars = Node3D.new()
	for k in 5:
		var s := Models.box(Vector3(0.12, 0.12, 0.12), Color(1.0, 0.85, 0.2))
		s.material_override = Models.mat(Color(1.0, 0.85, 0.2), 0.5, true)
		s.position = Vector3(cos(k * TAU / 5) * 0.45, 0, sin(k * TAU / 5) * 0.45)
		s.rotation = Vector3(0.6, 0.3, 0.8)
		stars.add_child(s)
	stars = Models.bake(stars)
	stars.visible = false
	add_child(stars)


func _bar(c: Color, w: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, 0.09)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	m.render_priority = 2 if w < 1.0 else 1
	mi.material_override = m
	mi.visible = false
	add_child(mi)
	return mi


func _clear() -> void:
	for n in [body, horse, cap]:
		if n != null:
			n.queue_free()
	body = null
	horse = null
	cap = null
	horse_anim = null


func _build(f: Fighter) -> void:
	_clear()
	cls = f.cls
	figure = Figure.new()
	figure.build(team, cls, f.id)
	body = figure
	add_child(figure)
	weapon = null
	shield = null
	match cls:
		"fante":
			weapon = Models.spear(2.9)
		"balestriere":
			weapon = Models.crossbow()
		"pavesaro":
			weapon = Models.sword()
			shield = Models.pavese(team)
			shield.scale = Vector3(1.25, 1.25, 1.25)
		"alfiere":
			weapon = Models.banner(team, 3.4, Vector2(1.0, 1.25))
		"cavaliere":
			weapon = Models.lance(team)
	if weapon != null:
		if cls == "pavesaro":
			weapon.rotation.x = PI
			figure.hand_r.add_child(weapon)
		else:
			figure.torso.add_child(weapon)
	if shield != null:
		figure.torso.add_child(shield)
	carry_point = Node3D.new()
	carry_point.position = Vector3(0, 0.05, 0.5)
	figure.torso.add_child(carry_point)
	if f.mounted():
		horse = scene("res://assets/models/horse/animal-horse.glb").instantiate()
		horse.scale = Vector3.ONE * 3.4
		horse.rotation.y = PI * 0.5
		add_child(horse)
		_coat(horse, f.id)
		horse_anim = _find(horse, "AnimationPlayer") as AnimationPlayer
		if horse_anim != null:
			for a in ["walk", "run"]:
				if horse_anim.has_animation(a):
					horse_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		# A caparison in the commune's colours, the arms on its flanks.
		var cn := Node3D.new()
		cn.add_child(Models.box(Vector3(0.9, 0.55, 1.75), Defs.TEAM_MAIN[team], Vector3(0, 0, 0)))
		for sd in [-1, 1]:
			var face := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.9, 0.5)
			face.mesh = q
			face.material_override = Models.arms_mat(team)
			face.position = Vector3(sd * 0.46, 0, 0)
			face.rotation.y = sd * PI * 0.5
			cn.add_child(face)
		cap = Models.bake(cn)
		cap.position = Vector3(0, 1.12, 0.1)
		add_child(cap)
		figure.position = Vector3(0, 0.85, 0)


## A horse's coat: chestnut, bay or grey, darker legs, mane and tail.
func _coat(n: Node, variant: int) -> void:
	var coats := [Color(0.48, 0.28, 0.16), Color(0.36, 0.22, 0.13), Color(0.62, 0.58, 0.52), Color(0.30, 0.20, 0.14)]
	var body_c: Color = coats[variant % coats.size()]
	for c in n.get_children():
		if c is MeshInstance3D:
			var nm := String(c.name).to_lower()
			var col := body_c
			if nm.contains("leg"):
				col = body_c.darkened(0.45)
			elif nm.contains("tail"):
				col = Color(0.12, 0.09, 0.07)
			c.material_override = Models.mat(col, 0.9)
		_coat(c, variant)


func _find(n: Node, type: String) -> Node:
	if n.get_class() == type:
		return n
	for c in n.get_children():
		var r := _find(c, type)
		if r != null:
			return r
	return null


## Where each class holds its arms, for the pose of the moment.
func _hold(state: String, t: float) -> void:
	match cls:
		"fante":
			if state == "thrust":
				var k := sin(clampf(1.0 - t / 0.45, 0.0, 1.0) * PI)
				weapon.position = Vector3(0.22, 0.32, -0.9 + k * 0.7)
				weapon.rotation = Vector3(PI * 0.5 - 0.06, 0, 0)
			elif state == "down":
				weapon.position = Vector3(0.4, 0.0, 0.2)
				weapon.rotation = Vector3(0.9, 0, 0.3)
			else:
				weapon.position = Vector3(0.40, -0.45, 0.12)
				weapon.rotation = Vector3(0.12, 0, 0)
		"balestriere":
			if state in ["shoot", "aim"]:
				weapon.position = Vector3(0.06, 0.36, 0.30)
				weapon.rotation = Vector3(0.0, 0, 0)
			else:
				weapon.position = Vector3(0.2, 0.12, 0.26)
				weapon.rotation = Vector3(0.75, 0.3, 0)
		"alfiere":
			var tilt := 0.0
			if state == "strike":
				tilt = sin(clampf(1.0 - t / 0.45, 0.0, 1.0) * PI) * 0.9
			weapon.position = Vector3(0.38, -0.55, 0.1)
			weapon.rotation = Vector3(tilt, 0, 0)
		"cavaliere":
			var k2 := 0.0
			if state == "ride_strike":
				k2 = sin(clampf(1.0 - t / 0.45, 0.0, 1.0) * PI)
			weapon.position = Vector3(0.32, 0.32, -1.1 + k2 * 0.6)
			weapon.rotation = Vector3(PI * 0.5 - 0.1 - k2 * 0.05, 0, 0)
	if shield != null:
		if state == "block":
			shield.position = Vector3(0.0, -0.18, 0.55)
			shield.rotation = Vector3(0.05, 0, 0)
		else:
			shield.position = Vector3(-0.36, 0.2, -0.02)
			shield.rotation = Vector3(0, -PI * 0.5, 0)


## Puts the view where the fighter is and poses it.
func sync(f: Fighter, sim: Sim, dt: float, cam_pos: Vector3) -> void:
	if f.cls != cls:
		_build(f)
	var target := Vector3(f.pos.x, f.y, f.pos.y)
	if shown_pos.distance_to(target) > 6.0 or is_me:
		shown_pos = target
	else:
		shown_pos = shown_pos.lerp(target, clampf(dt * 14.0, 0.0, 1.0))
	position = shown_pos
	var want_yaw := atan2(cos(f.h), sin(f.h))
	yaw = lerp_angle(yaw, want_yaw, clampf(dt * 16.0, 0.0, 1.0))
	rotation.y = yaw
	var carrying := sim.b_state == Sim.B.CARRIED and sim.b_carrier == f.id
	var spd := f.speed
	var state := "idle"
	var t := 0.0
	if f.down:
		state = "down"
	elif horse != null:
		state = "ride_strike" if f.swing > 0.0 else "ride"
		t = f.swing
	elif f.swing > 0.0:
		state = "thrust" if cls == "fante" else "strike"
		t = f.swing
	elif f.shot > 0.0:
		state = "shoot"
		t = f.shot
	elif carrying:
		state = "carry"
	elif f.block:
		state = "block"
	elif spd > 6.0:
		state = "run"
	elif spd > 0.4:
		state = "walk"
	elif cls == "balestriere" and f.in_aim_id != 0:
		state = "aim"
	figure.pose(state, spd, dt, t)
	if weapon != null:
		_hold(state, t)
		weapon.visible = not carrying or cls == "cavaliere"
	stars.visible = f.down
	if f.down:
		stars.position = Vector3(0, 0.9, -0.4)
		stars.rotation.y += dt * 4.0
	if horse != null:
		horse.visible = not f.down
		cap.visible = not f.down
		figure.position = Vector3(0, 0.85, 0) if not f.down else Vector3.ZERO
		if horse_anim != null and not f.down:
			if spd > 6.5:
				_horse_play("run", spd / 9.0)
			elif spd > 0.4:
				_horse_play("walk", spd / 3.0)
			else:
				horse_anim.pause()
	# Markers: the team's diamond above the head, the hit points when hurt.
	var top := 2.15 if horse == null or f.down else 3.05
	marker.position = Vector3(0, top + 0.35, 0)
	var dist := cam_pos.distance_to(global_position)
	marker.visible = not is_me and not f.down
	marker.scale = Vector3.ONE * clampf(dist / 25.0, 0.6, 2.5)
	var hurt := f.hp < f.max_hp() and not f.down and dist < 40.0
	hp_back.visible = hurt
	hp_bar.visible = hurt
	if hurt:
		var frac := clampf(float(f.hp) / f.max_hp(), 0.0, 1.0)
		hp_back.position = Vector3(0, top + 0.05, 0)
		hp_bar.position = Vector3(0, top + 0.05, 0)
		hp_bar.scale = Vector3(frac, 1, 1)
	name_label.visible = not f.bot and not is_me and not f.down and dist < 45.0
	if name_label.visible:
		name_label.text = f.name
		name_label.position = Vector3(0, top + 0.6, 0)
		name_label.modulate = Defs.TEAM_UI[team].lightened(0.4)
	if flash > 0.0:
		flash -= dt
		figure.scale = Vector3.ONE * (1.0 + sin(flash * 40.0) * 0.04)
	else:
		figure.scale = Vector3.ONE


func _horse_play(a: String, speed: float) -> void:
	if horse_anim == null or not horse_anim.has_animation(a):
		return
	if horse_anim.current_animation != a or not horse_anim.is_playing():
		horse_anim.play(a, 0.2)
	horse_anim.speed_scale = clampf(speed, 0.5, 2.5)


func hit_flash() -> void:
	flash = 0.25
