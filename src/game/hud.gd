class_name Hud
extends Control
## Over the field: the score and the clock, where the bucket is, the player's strength and
## breath, the map, the news of the fight, Tassoni's lines, the fallen's wait and class choice.

var game  # the Game
var top: VBoxContainer
var score_l: Label
var clock_l: Label
var bucket_l: Label
var msg_l: Label
var msg_t := 0.0
var quip_box: PanelContainer
var quip_l: Label
var quip_ref: Label
var quip_t := 0.0
var feed_box: VBoxContainer
var player_box: VBoxContainer
var cls_l: Label
var hp_bar: ProgressBar
var st_bar: ProgressBar
var cd_bar: ProgressBar
var minimap: Control
var map_tex: ImageTexture
var down_box: PanelContainer
var down_l: Label
var down_cls: HBoxContainer
var hint_l: Label
var arrow: Control
var arrow_pos := Vector2(-1, -1)
var arrow_ang := 0.0
var arrow_text := ""
var board: PanelContainer
var board_grid: GridContainer
var small := false
var show_map := true


func _init(g) -> void:
	game = g


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UI.theme
	small = get_viewport_rect().size.x < 700
	top = VBoxContainer.new()
	top.size = Vector2(420, 90)
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	top.add_child(row)
	row.add_child(UI.arms_rect(Defs.BOLOGNA, 22 if small else 28, 28 if small else 35))
	score_l = UI.hud_label("0 – 0", 26 if small else 34, Color(1, 0.96, 0.86), UI.title_font)
	row.add_child(score_l)
	row.add_child(UI.arms_rect(Defs.MODENA, 22 if small else 28, 28 if small else 35))
	clock_l = UI.hud_label("", 16 if small else 19)
	clock_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(clock_l)
	bucket_l = UI.hud_label("", 14 if small else 17, Color(1.0, 0.88, 0.55))
	bucket_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bucket_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bucket_l.custom_minimum_size = Vector2(300 if small else 420, 0)
	top.add_child(bucket_l)

	msg_l = UI.hud_label("", 30 if small else 44, Color(1, 0.94, 0.75), UI.title_font)
	msg_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg_l.custom_minimum_size = Vector2(300, 0)
	msg_l.size = Vector2(700, 120)
	add_child(msg_l)

	quip_box = PanelContainer.new()
	quip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var qv := VBoxContainer.new()
	quip_box.add_child(qv)
	quip_l = UI.label("", 15 if small else 17, UI.INK, UI.quote_font)
	quip_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quip_l.custom_minimum_size = Vector2(280 if small else 420, 0)
	qv.add_child(quip_l)
	quip_ref = UI.label("", 12, Color(UI.INK, 0.7))
	quip_ref.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	qv.add_child(quip_ref)
	quip_box.modulate.a = 0.0
	add_child(quip_box)

	feed_box = VBoxContainer.new()
	feed_box.position = Vector2(10, 8)
	feed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(feed_box)

	player_box = VBoxContainer.new()
	player_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(player_box)
	cls_l = UI.hud_label("", 16 if small else 20, Color(1, 0.96, 0.86), UI.title_font)
	player_box.add_child(cls_l)
	hp_bar = _bar(Color(0.75, 0.18, 0.12))
	player_box.add_child(hp_bar)
	st_bar = _bar(Color(0.85, 0.72, 0.30))
	player_box.add_child(st_bar)
	cd_bar = _bar(Color(0.55, 0.65, 0.80))
	player_box.add_child(cd_bar)

	minimap = Control.new()
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.draw.connect(_draw_map)
	add_child(minimap)

	down_box = PanelContainer.new()
	down_box.mouse_filter = Control.MOUSE_FILTER_STOP
	var dv := VBoxContainer.new()
	down_box.add_child(dv)
	down_l = UI.label("", 20, UI.INK, UI.title_font)
	down_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dv.add_child(down_l)
	down_cls = HBoxContainer.new()
	down_cls.alignment = BoxContainer.ALIGNMENT_CENTER
	dv.add_child(down_cls)
	down_box.visible = false
	add_child(down_box)

	hint_l = UI.hud_label(I18n.t("keys_desktop"), 13, Color(1, 0.96, 0.86, 0.85))
	hint_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint_l)

	arrow = Control.new()
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	arrow.draw.connect(_draw_arrow)
	add_child(arrow)

	board = PanelContainer.new()
	board.visible = false
	board_grid = GridContainer.new()
	board_grid.columns = 5
	board_grid.add_theme_constant_override("h_separation", 16)
	board.add_child(board_grid)
	add_child(board)
	resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	_layout.call_deferred()


func _bar(c: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(150 if small else 210, 9 if small else 11)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.07, 0.04, 0.7)
	bg.set_corner_radius_all(3)
	var fg := StyleBoxFlat.new()
	fg.bg_color = c
	fg.set_corner_radius_all(3)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	b.max_value = 1.0
	return b


func _layout() -> void:
	var s := get_viewport_rect().size
	small = s.x < 700
	var mm := 118.0 if small else 190.0
	var touch: bool = game.touch_mode
	minimap.size = Vector2(mm, mm * game.world.h / game.world.w)
	minimap.position = Vector2(s.x - minimap.size.x - 10, 10)
	if small:
		minimap.position.y = 64
	player_box.position = Vector2(12, s.y - (92 if not touch else 92 + 0.0)) if not touch else Vector2(12, 96)
	quip_box.position = Vector2(s.x * 0.5 - quip_box.size.x * 0.5, s.y - quip_box.size.y - (70 if not touch else 230))
	hint_l.size = Vector2(minf(s.x - 40, 900), 40)
	hint_l.position = Vector2(s.x * 0.5 - hint_l.size.x * 0.5, s.y - 34)
	hint_l.visible = not touch
	down_box.position = Vector2(s.x * 0.5 - down_box.size.x * 0.5, s.y * 0.30)
	board.position = Vector2(s.x * 0.5 - board.size.x * 0.5, s.y * 0.18)
	msg_l.size.x = minf(700, s.x - 20)
	msg_l.position = Vector2(s.x * 0.5 - msg_l.size.x * 0.5, s.y * 0.24)
	top.position = Vector2(s.x * 0.5 - top.size.x * 0.5, 6)
	if small:
		top.size.x = minf(300, s.x - minimap.size.x - 30)
		top.position.x = 8 if touch else s.x * 0.5 - top.size.x * 0.5
	if small:
		feed_box.position = Vector2(10, 64 + minimap.size.y + 8) if touch else Vector2(10, 8)


func set_score(sc: Array, mode: String) -> void:
	score_l.text = "%d – %d" % [sc[0], sc[1]]


func set_clock(secs: float, phase: String, t0_in: float) -> void:
	if phase == "wait":
		clock_l.text = I18n.t("countdown", [int(ceil(t0_in))])
	elif secs < 0:
		clock_l.text = ""
	else:
		clock_l.text = "%d:%02d" % [int(secs) / 60, int(secs) % 60]


func message(text: String, secs: float = 2.5, color: Color = Color(1, 0.94, 0.75)) -> void:
	msg_l.text = text
	msg_l.add_theme_color_override("font_color", color)
	msg_t = secs
	msg_l.modulate.a = 1.0


func quip(text: String, ref: String) -> void:
	quip_l.text = text
	quip_ref.text = "— " + ref
	quip_t = 7.0
	quip_box.reset_size()
	_layout()


func feed(text: String, color: Color = Color(1, 0.97, 0.9)) -> void:
	var l := UI.hud_label(text, 13 if small else 15, color)
	feed_box.add_child(l)
	while feed_box.get_child_count() > (3 if small else 5):
		feed_box.get_child(0).queue_free()
		feed_box.remove_child(feed_box.get_child(0))
	var tw := create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(l, "modulate:a", 0.0, 1.0)
	tw.tween_callback(l.queue_free)


func set_player(f: Fighter, cd: float, carrying: bool) -> void:
	if f == null:
		player_box.visible = false
		return
	player_box.visible = true
	cls_l.text = I18n.cls_name(f.cls) + (" · " + I18n.t("next_class", [I18n.cls_name(f.next_cls)]) if f.next_cls != "" else "")
	hp_bar.value = clampf(float(f.hp) / f.max_hp(), 0, 1)
	st_bar.value = f.stamina
	cd_bar.value = cd
	cd_bar.visible = not carrying


func show_down(f: Fighter, secs: float, allowed: Array, respawn: bool) -> void:
	var down := f != null and f.down
	down_box.visible = down
	if not down:
		return
	down_l.text = I18n.t("fallen", [int(ceil(secs))]) if respawn else I18n.t("fallen_wait")
	if down_cls.get_child_count() != allowed.size():
		for c in down_cls.get_children():
			c.queue_free()
		var k := 1
		for c in allowed:
			var b := UI.button("%d %s" % [k, I18n.cls_name(c)], func(): game.choose_class(c), 15)
			down_cls.add_child(b)
			k += 1
	for b in down_cls.get_children():
		var c: String = allowed[b.get_index()] if b.get_index() < allowed.size() else ""
		var chosen := (f.next_cls if f.next_cls != "" else f.cls) == c
		b.modulate = Color(1, 1, 1) if chosen else Color(0.8, 0.8, 0.8, 0.85)
	down_box.reset_size()
	down_box.position = Vector2(size.x * 0.5 - down_box.size.x * 0.5, size.y * 0.28)


func set_arrow(pos: Vector2, ang: float, text: String) -> void:
	arrow_pos = pos
	arrow_ang = ang
	arrow_text = text
	arrow.queue_redraw()


func _draw_arrow() -> void:
	if arrow_pos.x < 0:
		return
	var p := arrow_pos
	var d := Vector2(cos(arrow_ang), sin(arrow_ang))
	var n := d.orthogonal()
	var pts := PackedVector2Array([p + d * 18, p - d * 10 + n * 12, p - d * 4, p - d * 10 - n * 12])
	arrow.draw_colored_polygon(pts, Color(1.0, 0.82, 0.3, 0.95))
	arrow.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.2, 0.1, 0.05), 2.0)
	if arrow_text != "":
		arrow.draw_string(UI.body_font, p - d * 34 - Vector2(16, -6), arrow_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.95, 0.8))


func set_map(img: Image) -> void:
	map_tex = ImageTexture.create_from_image(img)


func _process(dt: float) -> void:
	if msg_t > 0.0:
		msg_t -= dt
		if msg_t < 0.6:
			msg_l.modulate.a = clampf(msg_t / 0.6, 0, 1)
	if quip_t > 0.0:
		quip_t -= dt
		quip_box.modulate.a = clampf(minf(quip_t, 7.0 - quip_t) * 2.0, 0.0, 0.95)
	if show_map:
		minimap.queue_redraw()
	minimap.visible = show_map


func _draw_map() -> void:
	if map_tex == null or game.sim == null:
		return
	var r := Rect2(Vector2.ZERO, minimap.size)
	minimap.draw_texture_rect(map_tex, r, false, Color(1, 1, 1, 0.92))
	minimap.draw_rect(r, Color(0.2, 0.12, 0.05), false, 2.0)
	var w: World = game.world
	var to := func(p: Vector2) -> Vector2:
		return Vector2((p.x / w.w + 0.5) * r.size.x, (p.y / w.h + 0.5) * r.size.y)
	var sim: Sim = game.sim
	for t in 2:
		var g: Dictionary = w.goals[t]
		if sim.can_score(t):
			minimap.draw_arc(to.call(g["pos"]), float(g["r"]) / w.w * r.size.x + 2, 0, TAU, 16, Defs.TEAM_UI[t], 2.0)
	var me: Fighter = game.me()
	for id in sim.ids:
		var f: Fighter = sim.fighters[id]
		if f.down:
			continue
		var p: Vector2 = to.call(f.pos)
		if f == me:
			var d := f.facing()
			minimap.draw_colored_polygon(PackedVector2Array([p + d * 7, p + d.orthogonal() * 4 - d * 3, p - d.orthogonal() * 4 - d * 3]), Color(1, 1, 0.8))
		elif f.team == me.team if me != null else true:
			minimap.draw_circle(p, 2.5, Defs.TEAM_UI[f.team].lightened(0.3))
		else:
			minimap.draw_circle(p, 2.5, Defs.TEAM_UI[f.team])
	var bp: Vector2 = to.call(sim.b_pos)
	var show_bucket: bool = sim.b_state != Sim.B.CARRIED or sim.rules["carrier_marker"] or (me != null and sim.carrier() != null and sim.carrier().team == me.team)
	if show_bucket:
		minimap.draw_circle(bp, 5.0, Color(0.15, 0.08, 0.02))
		minimap.draw_circle(bp, 3.6, Color(1.0, 0.8, 0.25))


func show_board(on: bool) -> void:
	board.visible = on
	if not on:
		return
	for c in board_grid.get_children():
		c.queue_free()
	for h in ["", I18n.t("class"), I18n.t("stat_goals"), I18n.t("stat_ko"), I18n.t("stat_falls")]:
		board_grid.add_child(UI.label(h, 14, Color(UI.INK, 0.7)))
	var sim: Sim = game.sim
	for t in 2:
		for id in sim.ids:
			var f: Fighter = sim.fighters[id]
			if f.team != t:
				continue
			var nm := UI.label(f.name + (" (" + I18n.t("bot") + ")" if f.bot else ""), 15, Defs.TEAM_UI[t].darkened(0.3))
			board_grid.add_child(nm)
			board_grid.add_child(UI.label(I18n.cls_name(f.cls), 15))
			board_grid.add_child(UI.label(str(f.st["goals"]), 15))
			board_grid.add_child(UI.label(str(f.st["ko"]), 15))
			board_grid.add_child(UI.label(str(f.st["falls"]), 15))
	board.reset_size()
	board.position = Vector2(size.x * 0.5 - board.size.x * 0.5, size.y * 0.15)
