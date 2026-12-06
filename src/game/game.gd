class_name Game
extends Node3D
## A match on screen: the map, the fighters, the bucket, the camera behind the player, the
## controls (keys and mouse, or touch), the HUD, the sounds; offline (with an in-place bus) or
## online (with the room's, src/net/netbus.gd). Also the title screen's background, where the
## computer fighters play on their own ("attract").

signal ended(info: Dictionary)

var app
var world: World
var sim: Sim
var bus
var bots: Bots
var scenery: Scenery
var views := {}
var bucket_node: Node3D
var beam: MeshInstance3D
var bolt_nodes := {}
var cam: Camera3D
var cam_yaw := 0.0
var cam_pitch := 0.32
var cam_dist := 7.0
var shake := 0.0
var hud: Hud
var touch: TouchControls
var touch_mode := false
var my_id := 0
var online := false
var attract := false
var mode := "secchia"
var paused := false
var audio: Audio
var rng := RandomNumberGenerator.new()
var sun: DirectionalLight3D
var env: WorldEnvironment
var puffs: Array[CPUParticles3D] = []
var _face_t := 0.0
var _quip_cd := 0.0
var _ended_sent := false
var _board := false
var _stats := {"carry_falls": 0, "blocks": 0, "goals": 0, "ko": 0, "ko_knight_on_foot": 0, "rally_max": 0, "carrier_bolt": 0, "passed_then_goal": false}
var _last_pass_from := 0
var _attract_t := 0.0


func _ready() -> void:
	rng.randomize()


# ---------------------------------------------------------------------------------------------
# Setting up

func _build_world(map_id: String, quality: int) -> void:
	world = World.load_map(map_id)
	world.for_mode(mode)
	scenery = Scenery.new()
	scenery.build(world, self, quality)
	_environment(quality)
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 900.0
	cam.near = 0.15
	add_child(cam)
	cam.current = true
	bucket_node = Models.bucket(1.25)
	add_child(bucket_node)
	beam = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.12
	cm.bottom_radius = 0.12
	cm.height = 30.0
	cm.radial_segments = 8
	beam.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(1.0, 0.85, 0.35, 0.35)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	for i in 10:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.amount = 14
		p.lifetime = 0.7
		p.explosiveness = 0.95
		p.direction = Vector3.UP
		p.spread = 70.0
		p.initial_velocity_min = 1.5
		p.initial_velocity_max = 3.5
		p.gravity = Vector3(0, -2.0, 0)
		p.scale_amount_min = 0.25
		p.scale_amount_max = 0.5
		var sm := SphereMesh.new()
		sm.radius = 0.35
		sm.height = 0.7
		sm.radial_segments = 6
		sm.rings = 3
		p.mesh = sm
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.8, 0.72, 0.58, 0.7)
		pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.vertex_color_use_as_albedo = true
		p.material_override = pm
		var grad := Gradient.new()
		grad.set_color(0, Color(1, 1, 1, 0.8))
		grad.set_color(1, Color(1, 1, 1, 0.0))
		p.color_ramp = grad
		add_child(p)
		puffs.append(p)


func _environment(quality: int) -> void:
	env = WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.42, 0.53, 0.66)
	sm.sky_horizon_color = Color(0.86, 0.78, 0.66)
	sm.ground_horizon_color = Color(0.70, 0.64, 0.55)
	sm.ground_bottom_color = Color(0.35, 0.32, 0.26)
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.60, 0.70)
	e.ambient_light_energy = 0.5
	e.tonemap_exposure = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.84, 0.79, 0.70)
	e.fog_density = 0.0018
	e.fog_aerial_perspective = 0.2
	e.fog_sky_affect = 0.15
	env.environment = e
	add_child(env)
	# A low November sun from the south-west: the battle was fought towards evening.
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-26, -140, 0)
	sun.light_color = Color(1.0, 0.92, 0.82)
	sun.light_energy = 0.85
	sun.shadow_enabled = quality > 0 and app != null and app.opt("shadows", true)
	sun.directional_shadow_max_distance = 70.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)


func _make_views() -> void:
	for id in sim.ids:
		_view_for(sim.fighters[id])


func _view_for(f: Fighter) -> FighterView:
	if views.has(f.id):
		return views[f.id]
	var v := FighterView.new()
	add_child(v)
	v.setup(f, f.id == my_id)
	views[f.id] = v
	return v


func _hud() -> void:
	if attract:
		hud = null
		return
	hud = Hud.new(self)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	layer.add_child(hud)
	if app != null and app.params.has("nohud"):
		layer.visible = false
		hud.set_map(scenery.minimap_image)
		hud.show_map = app == null or app.opt("minimap", true)
		touch = TouchControls.new()
		layer.add_child(touch)
		touch.visible = touch_mode
		touch.pressed.connect(_on_touch_button)


func _connect_sim() -> void:
	sim.fx.connect(_on_fx)


## A match against the computer, or the title screen's (attract = true).
func start_offline(m: String, rules: Dictionary, team: int, cls: String, pname: String, is_attract: bool = false) -> void:
	mode = m
	attract = is_attract
	var quality: int = app.quality() if app != null else 1
	_build_world(Defs.MODES[mode]["map"], quality)
	bus = Bus.new()
	sim = Sim.new()
	sim.bus = bus
	bus.sim = sim
	var humans := [] if attract else [{"owner": 1, "team": team, "cls": cls, "name": pname}]
	var r := rules.duplicate()
	if attract:
		r["time_limit"] = 0
		r["score_limit"] = 9
	var specs := Roster.make(Rules.sanitize(r), mode, humans, 1, rng.randi())
	bus.t = 0
	sim.setup(world, r, mode, specs, 3000 if not attract else 0, rng.randi())
	bots = Bots.new(sim, int(sim.rules["bot_level"]), rng.randi())
	my_id = 0 if attract else 1
	_make_views()
	_connect_sim()
	_hud()
	_goal_rings()
	_debug_hide()
	var me := me()
	if me != null:
		cam_yaw = me.h
	else:
		cam_yaw = 0.3
	if not attract:
		_quip("start")
		if audio:
			audio.play("drum")


## A line-up of every fighter of both sides by the well, for looking at them (?showcase=1).
func start_showcase() -> void:
	mode = "secchia"
	_build_world("campo", 2)
	bus = Bus.new()
	sim = Sim.new()
	sim.bus = bus
	bus.sim = sim
	var specs := []
	var id := 1
	for t in 2:
		for c in Defs.CLASS_ORDER:
			specs.append({"id": id, "team": t, "cls": c, "owner": 1, "bot": true, "name": I18n.cls_name(c)})
			id += 1
	sim.setup(world, Rules.defaults(), mode, specs, 999999, 1)
	var base: Vector2 = world.points["pozzo_campo"] + Vector2(6, 4)
	for f in sim.fighters.values():
		var k: int = (f.id - 1) % 5
		f.pos = base + Vector2(k * 3.2 - 6.4, f.team * 5.0)
		f.h = -PI * 0.5 if f.team == 0 else -PI * 0.5
		f.y = world.height_v(f.pos)
	_make_views()
	attract = true
	set_process(false)
	# Poses: Bologna's pavesaro planted, Modena's knight striking, a crossbowman shooting, a
	# spearman thrusting, Modena's spearman carrying the bucket.
	sim.fighters[3].block = true
	sim.fighters[6].swing = 0.2
	sim.fighters[7].shot = 0.3
	sim.fighters[4].swing = 0.22
	sim.b_state = Sim.B.CARRIED
	sim.b_carrier = 9
	var close: bool = app != null and app.params.get("showcase", "1") == "2"
	for f in sim.fighters.values():
		views[f.id].sync(f, sim, 1.0, Vector3.ZERO)
		views[f.id].marker.visible = false
	var c := Vector3(base.x, world.height_v(base) + 2.2, base.y - 11.0)
	if close:
		c = Vector3(base.x + 2.0, world.height_v(base) + 2.0, base.y - 5.5)
	cam.position = c
	cam.look_at(Vector3(base.x + (2.0 if close else 0.0), world.height_v(base) + 1.0, base.y + 2.5), Vector3.UP)
	set_process(true)
	paused = true
	bucket_node.position = Vector3(base.x + 9.0, world.height_v(base + Vector2(9, 0)) + 0.05, base.y - 2.0)


## An online match: the room's bus (NetBus) and the start event's roster.
func start_online(netbus, start: Dictionary) -> void:
	online = true
	mode = start.get("mode", "secchia")
	var quality: int = app.quality() if app != null else 1
	_build_world(Defs.MODES[mode]["map"], quality)
	bus = netbus
	sim = Sim.new()
	sim.bus = bus
	sim.host = int(start.get("host", bus.host))
	bus.sim = sim
	sim.setup(world, start.get("rules", {}), mode, start.get("fighters", []), int(start.get("t0", 0)), int(start.get("seed", 1)))
	bots = Bots.new(sim, int(sim.rules["bot_level"]), int(start.get("seed", 1)) + bus.me)
	my_id = 0
	for id in sim.ids:
		if sim.fighters[id].owner == bus.me and not sim.fighters[id].bot:
			my_id = id
	_make_views()
	_connect_sim()
	_hud()
	_goal_rings()
	var me := me()
	if me != null:
		cam_yaw = me.h
	_quip("start")


## Only the goals that count in this mode are marked (in the scenarios, only Modena's).
func _goal_rings() -> void:
	for t in 2:
		var ring := scenery.root.get_node_or_null("Goal%d" % t)
		if ring != null:
			ring.visible = sim.can_score(t)


## For measuring: ?hide=Trees,Terrain,fighters,hud... hides those layers.
func _debug_hide() -> void:
	if app == null or not app.params.has("hide"):
		return
	var names: Array = str(app.params["hide"]).split(",")
	for c in scenery.root.get_children():
		if names.has(String(c.name).rstrip("0123456789")) or names.has("scenery"):
			c.visible = false
	if names.has("fighters"):
		for v in views.values():
			v.visible = false
	if names.has("hud") and hud != null:
		hud.visible = false
	if names.has("sky"):
		env.environment.background_mode = Environment.BG_COLOR
	if names.has("fog"):
		env.environment.fog_enabled = false


func me() -> Fighter:
	return sim.fighters.get(my_id) if sim != null else null


# ---------------------------------------------------------------------------------------------
# Input

func _unhandled_input(ev: InputEvent) -> void:
	if attract or sim == null:
		return
	if ev is InputEventScreenTouch or ev is InputEventScreenDrag:
		if not touch_mode:
			touch_mode = true
			touch.visible = true
			hud._layout()
		return
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = (app.opt("sens", 1.0) if app != null else 1.0) * 0.0032
		cam_yaw += ev.relative.x * sens
		var inv := -1.0 if app != null and app.opt("invert", false) else 1.0
		cam_pitch = clampf(cam_pitch + ev.relative.y * sens * inv, -0.25, 1.15)
	elif ev is InputEventMouseButton and ev.pressed and not touch_mode:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not paused:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
	if ev.is_action_pressed("pause"):
		if app != null:
			app.toggle_pause()
	if ev.is_action_pressed("scores"):
		_board = true
	elif ev.is_action_released("scores"):
		_board = false
	for k in 5:
		if ev.is_action_pressed("class_%d" % (k + 1)):
			var allowed := Rules.classes(sim.rules)
			if k < allowed.size():
				choose_class(allowed[k])


func choose_class(c: String) -> void:
	var f := me()
	if f == null:
		return
	bus.send("cls", {"f": f.id, "c": c})


func _on_touch_button(a: String) -> void:
	var f := me()
	if f == null:
		return
	match a:
		"attack":
			_do_attack(f)
		"pass":
			f.in_pass = true
		"drop":
			f.in_drop = true
		"rally":
			f.in_rally = true


## Turns toward the best target in front (aim assist) and strikes or shoots.
func _do_attack(f: Fighter) -> void:
	f.in_attack = true
	_face_t = 0.4
	var assist: bool = touch_mode or app == null or app.opt("aim", true)
	var t := _pick_target(f, cam_yaw, deg_to_rad(40 if assist else 12))
	if t != null:
		f.in_face = (t.pos - f.pos).angle()
		f.in_aim_id = t.id if assist or f.def()["weapon"] == "bolt" else 0
		if not assist:
			f.in_aim_id = 0
	else:
		f.in_face = cam_yaw
		f.in_aim_id = 0
	f.in_face_set = true
	f.h = f.in_face if f.def()["weapon"] == "bolt" else f.h
	f.in_aim_pitch = clampf((0.30 - cam_pitch) * 0.7, -0.25, 0.5)


func _pick_target(f: Fighter, yaw: float, cone: float) -> Fighter:
	var d := f.def()
	var reach: float = float(d.get("range", 0.0)) if d["weapon"] == "bolt" else float(d["reach"]) + 2.5
	var best: Fighter = null
	var bs := INF
	for id in sim.ids:
		var g: Fighter = sim.fighters[id]
		if g.down or (g.team == f.team and not sim.rules["friendly_fire"]) or g == f:
			continue
		var to := g.pos - f.pos
		var dist := to.length()
		if dist > reach:
			continue
		var ang := absf(angle_difference(yaw, to.angle()))
		if ang > cone and dist > 2.0:
			continue
		var s := dist + ang * 10.0 - (6.0 if sim.carrier() == g else 0.0)
		if s < bs:
			bs = s
			best = g
	return best


func _read_input(dt: float) -> void:
	var f := me()
	if f == null or paused:
		return
	var mv := Vector2.ZERO
	if touch_mode and touch != null:
		mv = Vector2(touch.stick.x, -touch.stick.y)
		var lk := touch.take_look()
		cam_yaw += lk.x * 0.006
		cam_pitch = clampf(cam_pitch + lk.y * 0.004, -0.2, 1.1)
		f.in_sprint = touch.held.has("sprint")
		f.in_block = touch.held.has("block")
		if touch.held.has("attack") and f.def()["weapon"] == "melee":
			_do_attack(f)
	else:
		mv = Vector2(Input.get_action_strength("right") - Input.get_action_strength("left"),
			Input.get_action_strength("forward") - Input.get_action_strength("back"))
		f.in_sprint = Input.is_action_pressed("sprint")
		f.in_block = Input.is_action_pressed("block")
		if Input.is_action_pressed("attack") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_do_attack(f)
		if Input.is_action_just_pressed("pass_bucket"):
			f.in_pass = true
		if Input.is_action_just_pressed("drop_bucket"):
			f.in_drop = true
		if Input.is_action_just_pressed("rally"):
			f.in_rally = true
	var fwd := Vector2(cos(cam_yaw), sin(cam_yaw))
	var right := Vector2(-sin(cam_yaw), cos(cam_yaw))
	f.in_move = (fwd * mv.y + right * mv.x).limit_length(1.0)
	_face_t -= dt
	if f.in_block:
		f.in_face_set = true
		f.in_face = cam_yaw
	elif _face_t <= 0.0:
		f.in_face_set = false
	if touch_mode and touch != null:
		var carrying := sim.b_state == Sim.B.CARRIED and sim.b_carrier == f.id
		touch.show_buttons({"attack": not (carrying and sim.rules["carrier_unarmed"]), "block": f.cls == "pavesaro" and sim.rules["pavese_block"],
			"sprint": sim.rules["sprint"], "pass": carrying and sim.rules["pass"], "drop": carrying and sim.rules["drop"],
			"rally": f.cls == "alfiere" and sim.rules["banner_rally"] and not carrying})


# ---------------------------------------------------------------------------------------------
# The frame

func _process(dt: float) -> void:
	if sim == null:
		return
	dt = minf(dt, float(app.params.get("maxdt", "0.1")) if app != null else 0.1)
	if not online:
		if paused:
			if attract and my_id == 0 and bucket_node != null and sim.b_state == Sim.B.CARRIED:
				_update_views(0.0)
			return
		bus.advance(dt)
	else:
		bus.poll(dt)
	_read_input(dt)
	if bus.is_host():
		bots.think(dt)
	sim.step(dt)
	bus.flush()
	if online:
		bus.publish_states(sim, my_id)
	_update_views(dt)
	_update_camera(dt)
	_update_hud(dt)
	if attract:
		_attract_t += dt
	if sim.phase == "end" and not _ended_sent:
		_ended_sent = true
		get_tree().create_timer(2.5).timeout.connect(func(): ended.emit(_result()))


func _update_views(dt: float) -> void:
	var cp := cam.global_position
	for id in sim.ids:
		var f: Fighter = sim.fighters[id]
		var v := _view_for(f)
		v.sync(f, sim, dt, cp)
	# The bucket.
	var ms := sim.now()
	beam.visible = sim.bucket_free()
	match sim.b_state:
		Sim.B.WELL:
			var p := sim.b_well
			bucket_node.position = Vector3(p.x + 0.55, world.height_v(p) + 1.02, p.y + 0.3)
			bucket_node.rotation = Vector3(0, 0.4, 0)
		Sim.B.CARRIED:
			var c := sim.carrier()
			if c != null and views.has(c.id) and views[c.id].carry_point != null and views[c.id].carry_point.is_inside_tree():
				bucket_node.global_position = views[c.id].carry_point.global_position + Vector3(0, -0.45, 0)
				bucket_node.rotation = Vector3(0, views[c.id].rotation.y, 0)
		Sim.B.DROPPED:
			var p2 := sim.b_pos
			bucket_node.position = Vector3(p2.x, world.height_v(p2) + 0.05, p2.y)
			bucket_node.rotation = Vector3(0.0, 1.0, 1.3)
		Sim.B.FLYING:
			var span := float(sim.b_land - sim.b_since) if sim.b_since < sim.b_land else 600.0
			var start := sim.b_land - span
			var t := clampf((ms - start) / maxf(1.0, span), 0.0, 1.0)
			var a := sim.b_from.lerp(sim.b_pos, t)
			var y := lerpf(world.height_v(sim.b_from) + 1.4, world.height_v(sim.b_pos) + 0.1, t) + sin(t * PI) * 3.0
			bucket_node.position = Vector3(a.x, y, a.y)
			bucket_node.rotation = Vector3(t * 8.0, 0, t * 5.0)
	beam.position = bucket_node.position + Vector3(0, 15.0, 0)
	# Bolts in flight.
	var seen := {}
	for b in sim.bolts:
		var id: int = b["id"]
		seen[id] = true
		var n: MeshInstance3D = bolt_nodes.get(id)
		if n == null:
			n = MeshInstance3D.new()
			var bx := BoxMesh.new()
			bx.size = Vector3(0.05, 0.05, 0.7)
			n.mesh = bx
			n.material_override = Models.mat(Models.WOOD_LIGHT)
			add_child(n)
			bolt_nodes[id] = n
		var p: Vector3 = b["p"]
		var d: Vector3 = b["d"]
		n.position = p
		if d.length() > 0.01:
			n.look_at(p + d, Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT)
	for id in bolt_nodes.keys():
		if not seen.has(id):
			bolt_nodes[id].queue_free()
			bolt_nodes.erase(id)


func _update_camera(dt: float) -> void:
	var f := me()
	var target: Vector3
	var spectate: bool = app != null and app.params.has("spectate") and not attract
	if spectate:
		var c2 := sim.carrier()
		var focus2 := sim.b_pos if c2 == null else c2.pos
		target = Vector3(focus2.x, world.height_v(focus2) + 1.6, focus2.y)
		cam_yaw += dt * 0.05
		cam_pitch = 0.36
		cam_dist = float(app.params.get("spectate", "14"))
	elif attract and app != null and app.params.has("look"):
		# A fixed view for screenshots: ?look=x,z,yaw,pitch,dist[,up] (degrees, metres).
		var lk: PackedFloat64Array = str(app.params["look"]).split_floats(",")
		if lk.size() >= 5:
			var lp := Vector2(lk[0], lk[1])
			target = Vector3(lp.x, world.height_v(lp) + (lk[5] if lk.size() > 5 else 1.5), lp.y)
			cam_yaw = deg_to_rad(lk[2])
			cam_pitch = deg_to_rad(lk[3])
			cam_dist = lk[4]
		var back0 := Vector3(cos(cam_yaw), 0, sin(cam_yaw))
		cam.position = target - back0 * cam_dist * cos(cam_pitch) + Vector3.UP * cam_dist * sin(cam_pitch)
		cam.look_at(target, Vector3.UP)
		return
	elif attract or f == null:
		# The title's camera: slowly round the bucket's well, or after the carrier.
		var c := sim.carrier()
		var focus := sim.b_pos if c == null else c.pos
		target = Vector3(focus.x, world.height_v(focus) + 2.0, focus.y)
		cam_yaw += dt * 0.06
		cam_pitch = 0.42
		cam_dist = 26.0
	else:
		var v: FighterView = views.get(f.id)
		var base := v.position if v != null else Vector3(f.pos.x, f.y, f.pos.y)
		target = base + Vector3(0, 2.6 if f.mounted() else 1.7, 0)
		cam_dist = lerpf(cam_dist, 9.5 if f.mounted() else 6.8, dt * 3.0)
		if f.down:
			cam_yaw += dt * 0.25
	var back := Vector3(cos(cam_yaw), 0, sin(cam_yaw))
	var pos := target - back * cam_dist * cos(cam_pitch) + Vector3.UP * cam_dist * sin(cam_pitch)
	var ground := world.height(pos.x, pos.z) + 0.6
	if pos.y < ground:
		pos.y = ground
	if shake > 0.0:
		shake = maxf(0.0, shake - dt * 2.5)
		pos += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.25
	if attract or spectate:
		cam.position = cam.position.lerp(pos, clampf(dt * 1.5, 0, 1))
	else:
		cam.position = pos
	cam.look_at(target + back * 2.0, Vector3.UP)


func _update_hud(dt: float) -> void:
	if attract or hud == null:
		return
	var f := me()
	hud.set_score(sim.score, mode)
	var ms := sim.now()
	hud.set_clock(sim.time_left(), sim.phase, (sim.t0 - ms) / 1000.0)
	var c := sim.carrier()
	var txt := ""
	match sim.b_state:
		Sim.B.WELL:
			txt = I18n.t("at_well")
		Sim.B.CARRIED:
			if c == f:
				txt = I18n.t("you_carry_home") if mode == "corsa" else I18n.t("you_carry")
			elif c != null:
				txt = I18n.t("carried_by", [c.name if c.name != "" else I18n.team_name(c.team)])
		Sim.B.DROPPED:
			if sim.rules["bucket_return"]:
				txt = I18n.t("on_ground", [maxi(0, int(ceil((sim.b_dropped + int(sim.rules["return_time"]) * 1000 - ms) / 1000.0)))])
			else:
				txt = I18n.t("on_ground_stays")
		Sim.B.FLYING:
			txt = I18n.t("flying")
	hud.bucket_l.text = txt
	if f != null:
		var cd := clampf((ms - f.local_atk) / (float(f.def()["cooldown"]) * 1000.0), 0.0, 1.0)
		hud.set_player(f, cd, c == f)
		hud.show_down(f, (f.back_at - ms) / 1000.0, Rules.classes(sim.rules), sim.rules["respawn"])
	# The arrow to the bucket (or to the goal when carrying it).
	var aim_at: Vector3
	var label := ""
	if c == f and f != null:
		var g: Vector2 = world.goals[f.team]["pos"]
		aim_at = Vector3(g.x, world.height_v(g) + 1.0, g.y)
		label = "%d m" % int(f.pos.distance_to(g))
	else:
		aim_at = bucket_node.global_position + Vector3(0, 0.5, 0)
		if f != null:
			label = "%d m" % int(f.pos.distance_to(sim.b_pos))
	var vp := get_viewport().get_visible_rect().size
	var behind := cam.is_position_behind(aim_at)
	var sp := cam.unproject_position(aim_at)
	var margin := 40.0
	var on := not behind and sp.x > margin and sp.y > margin and sp.x < vp.x - margin and sp.y < vp.y - margin
	if on:
		hud.set_arrow(sp - Vector2(0, 46), PI * 0.5, label)
	else:
		var centre := vp * 0.5
		var dir := (sp - centre)
		if behind:
			dir = -dir
		var ang := dir.angle()
		var edge := centre + Vector2(cos(ang), sin(ang)) * minf(vp.x, vp.y) * 0.42
		hud.set_arrow(edge, ang, label)
	hud.show_board(_board or sim.phase == "end")


# ---------------------------------------------------------------------------------------------
# What happens

func _puff(at: Vector3, color: Color = Color(0.85, 0.78, 0.62), amount: int = 14) -> void:
	for p in puffs:
		if not p.emitting:
			p.global_position = at
			p.amount = amount
			p.color = color
			p.restart()
			p.emitting = true
			return


func _pos3(id: int) -> Vector3:
	var f: Fighter = sim.fighters.get(id)
	if f == null:
		return Vector3.ZERO
	return Vector3(f.pos.x, f.y + 1.2, f.pos.y)


func _name(id: int) -> String:
	var f: Fighter = sim.fighters.get(id)
	if f == null:
		return "?"
	if f.id == my_id:
		return I18n.t("you")
	return f.name if f.name != "" else I18n.team_name(f.team)


func _quip(on: String) -> void:
	if attract or hud == null or _quip_cd > 0.0 or (app != null and not app.opt("quips", true)):
		return
	var q := I18n.quote(on, rng)
	hud.quip(q[0], q[1])
	_quip_cd = 14.0
	get_tree().create_timer(14.0).timeout.connect(func(): _quip_cd = 0.0)


func _on_fx(kind: String, d: Dictionary) -> void:
	var me := me()
	match kind:
		"go":
			if hud != null:
				hud.message(I18n.t("go"), 1.6)
			if audio and not attract:
				audio.play("horn")
		"swing":
			if audio:
				audio.play("swing", _pos3(d["f"]), -4.0)
		"shoot":
			if audio:
				audio.play("bolt", _pos3(d["f"]), -2.0)
		"hit":
			var v: int = d["v"]
			if views.has(v):
				views[v].hit_flash()
			if audio:
				audio.play("clang" if rng.randf() < 0.5 else "thud", _pos3(v), -2.0)
			_puff(_pos3(v), Color(1.0, 0.95, 0.8), 8)
			if v == my_id:
				shake = 0.6
		"block":
			if audio:
				audio.play("block", _pos3(d["v"]))
			_puff(_pos3(d["v"]), Color(1.0, 0.9, 0.5), 6)
			if d["v"] == my_id:
				_stats["blocks"] += 1
				_achieve_check()
		"fall":
			var v2: int = d["v"]
			if audio:
				audio.play("fall", _pos3(v2), 0.0)
			_puff(_pos3(v2) - Vector3(0, 1.0, 0), Color(0.75, 0.66, 0.50), 18)
			if hud != null and d.get("a", 0) != 0:
				var col: Color = Defs.TEAM_UI[sim.fighters[d["a"]].team].lightened(0.35) if sim.fighters.has(d["a"]) else Color.WHITE
				hud.feed(I18n.t("knocked", [_name(d["a"]), _name(v2)]), col)
			if v2 == my_id:
				_quip("fall")
				if d.get("carrier", false):
					_stats["carry_falls"] += 1
			if d.get("a", 0) == my_id and sim.fighters.has(v2):
				_stats["ko"] += 1
				var vf: Fighter = sim.fighters[v2]
				if vf.mounted() and me != null and not me.mounted():
					_stats["ko_knight_on_foot"] += 1
				if d.get("carrier", false) and me != null and me.cls == "balestriere":
					_stats["carrier_bolt"] += 1
				_achieve_check()
		"pickup":
			if audio:
				audio.play("pickup", _pos3(d["f"]), 2.0)
			if hud != null:
				var t: int = d["team"]
				hud.message(I18n.t("carried_by", [_name(d["f"])]), 2.0, Defs.TEAM_UI[t].lightened(0.45))
			if d["f"] == my_id or rng.randf() < 0.3:
				_quip("pickup")
		"pass":
			_last_pass_from = d["f"]
			if audio:
				audio.play("swing", _pos3(d["f"]), 0.0, 0.7)
		"drop":
			pass
		"return":
			if hud != null:
				hud.message(I18n.t("returned"), 1.8)
			if audio:
				audio.play("splash", Vector3(sim.b_well.x, world.height_v(sim.b_well), sim.b_well.y))
		"saved":
			if hud != null:
				hud.message(I18n.t("saved", [_name(d["f"])]), 2.0, Defs.TEAM_UI[0].lightened(0.5))
		"goal":
			var team: int = d["team"]
			if hud != null:
				hud.message(I18n.t("goal", [I18n.t("modenesi") if team == Defs.MODENA else I18n.t("bolognesi")]), 3.0, Defs.TEAM_UI[team].lightened(0.5))
			if audio:
				audio.play("horn")
				audio.play("cheer", null, -6.0)
			_quip("goal")
			if d["f"] == my_id:
				_stats["goals"] += 1
				if _last_pass_from != 0 and _last_pass_from != my_id and sim.fighters.has(_last_pass_from) and sim.fighters[_last_pass_from].team == me.team:
					pass
				_achieve("LA_SECCHIA_E_NOSTRA")
				if _stats["carry_falls"] >= 2:
					_achieve("MOCK_EPIC")
			elif me != null and _last_pass_from == my_id and sim.fighters.has(d["f"]) and sim.fighters[d["f"]].team == me.team:
				_achieve("ELENA")
			_last_pass_from = 0
		"rally":
			if audio:
				audio.play("rally", _pos3(d["f"]))
			_puff(_pos3(d["f"]) + Vector3(0, 1.5, 0), Color(1.0, 0.85, 0.3), 20)
		"heal":
			if me != null and d.get("ids", []).size() >= 4 and sim.fighters.has(my_id) and me.cls == "alfiere":
				_achieve("GONFALONE")
		"end":
			if audio:
				audio.play("bell")
			_quip("end")
			_end_achievements(d)
		"back":
			pass


# ---------------------------------------------------------------------------------------------
# Achievements (openachievements, through the page: src/game/achievements.gd)

func _achieve(id: String) -> void:
	if attract or app == null:
		return
	app.achieve(id)


func _achieve_check() -> void:
	if _stats["blocks"] >= 5:
		_achieve("PAVESE")
	if _stats["ko_knight_on_foot"] >= 1:
		_achieve("CAPPONE")
	if _stats["carrier_bolt"] >= 1:
		_achieve("BALESTRA")


func _end_achievements(d: Dictionary) -> void:
	var f := me()
	if f == null or attract or app == null:
		return
	var w: int = d.get("winner", -1)
	app.stat_add("matches", 1)
	if _stats["goals"] > 0:
		app.stat_add("buckets", _stats["goals"])
	if _stats["ko"] > 0:
		app.stat_add("knockdowns", _stats["ko"])
	if online:
		_achieve("IN_COMPAGNIA")
	if w != f.team:
		return
	match mode:
		"zappolino":
			_achieve("PASSERINO" if f.team == Defs.MODENA else "PRATI_DI_SALETTO")
		"corsa":
			if f.team == Defs.MODENA:
				_achieve("PORTA_SAN_FELICE")
		"secchia":
			if sim.score[1 - f.team] == 0 and sim.score[f.team] >= 3:
				_achieve("PALIO")


func _result() -> Dictionary:
	var f := me()
	return {"winner": sim.winner, "why": sim.end_reason, "score": sim.score.duplicate(), "mode": mode,
		"team": f.team if f != null else -1, "online": online}
