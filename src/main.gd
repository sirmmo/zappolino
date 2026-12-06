extends Node
## Zappolino 1325: the app. Settings, the controls, the menus (title, a match against the
## computer, the rules and their presets, the history, the options, the credits, online), the
## match itself (src/game/game.gd), the achievements, and a small hook for browser tests.

var settings := {}
var rules := {}
var preset := "classica"
var solo := {"mode": "secchia", "team": Defs.MODENA, "cls": "fante"}
var audio: Audio
var game: Game
var attract: Game
var ui_layer: CanvasLayer
var screen: Control
var pause_box: Control
var params := {}
var online: Online
var achievements: Achievements
var _hook_t := 0.0

const CFG := "user://zappolino.cfg"


func _ready() -> void:
	UI.init()
	_rescale()
	get_tree().root.size_changed.connect(_rescale)
	_inputs()
	_load()
	params = _url_params()
	if params.has("lang"):
		settings["lang"] = params["lang"]
	if params.has("detail"):
		settings["detail"] = clampi(int(params["detail"]), 0, 2)
	if params.has("shadows"):
		settings["shadows"] = params["shadows"] != "0"
	I18n.lang = settings.get("lang", "it")
	audio = Audio.new()
	add_child(audio)
	audio.sfx_on = opt("sfx", true)
	achievements = Achievements.new()
	add_child(achievements)
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	online = Online.new(self)
	add_child(online)
	rules = Rules.for_mode(preset, solo["mode"])
	var saved_rules: Variant = settings.get("rules")
	if typeof(saved_rules) == TYPE_DICTIONARY:
		rules = Rules.sanitize(saved_rules)
		preset = settings.get("preset", "")
	solo.merge(settings.get("solo", {}), true)
	if params.has("team"):
		solo["team"] = Defs.BOLOGNA if params["team"] == "bologna" else Defs.MODENA
	if params.has("cls") and Defs.CLASSES.has(params["cls"]):
		solo["cls"] = params["cls"]
	_js("window.WavedashHook && window.WavedashHook.ready()")
	if params.has("showcase"):
		game = Game.new()
		game.app = self
		add_child(game)
		game.start_showcase()
		return
	if params.has("play"):
		solo["mode"] = params["play"] if Defs.MODES.has(params["play"]) else "secchia"
		solo["team"] = Defs.BOLOGNA if params.get("team", "modena") == "bologna" else Defs.MODENA
		solo["cls"] = params.get("cls", solo["cls"])
		rules = Rules.for_mode(params.get("preset", "classica"), solo["mode"])
		if params.has("size"):
			rules["team_size"] = int(params["size"])
		start_solo()
	elif params.has("room") or params.has("online"):
		_attract_start()
		online.open(params.get("room", ""))
	else:
		_attract_start()
		if params.has("reference"):
			show_reference(int(params["reference"]))
		elif not params.has("noui"):
			show_title()


func _process(dt: float) -> void:
	_hook_t -= dt
	if _hook_t <= 0.0:
		_hook_t = 0.25
		_hook()


## The interface's scale from the screen's short side: readable on a phone held either way,
## not huge on a big monitor.
func _rescale() -> void:
	var w := get_tree().root
	var sz: Vector2 = w.size
	var f := clampf(minf(sz.x, sz.y) / 640.0, 0.85, 1.6)
	if absf(w.content_scale_factor - f) > 0.01:
		w.content_scale_factor = f


# ---------------------------------------------------------------------------------------------
# Settings

func opt(k: String, d: Variant) -> Variant:
	return settings.get(k, d)


func set_opt(k: String, v: Variant) -> void:
	settings[k] = v
	_save()


func quality() -> int:
	var dflt := 0 if (DisplayServer.is_touchscreen_available() or get_viewport().get_visible_rect().size.x < 800) else 1
	return int(opt("detail", dflt))


func _load() -> void:
	var cf := ConfigFile.new()
	if cf.load(CFG) == OK:
		for k in cf.get_section_keys("s"):
			settings[k] = cf.get_value("s", k)


func _save() -> void:
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("s", k, settings[k])
	cf.save(CFG)


func _inputs() -> void:
	var keys := {
		"forward": [KEY_W, KEY_UP, KEY_Z], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT, KEY_Q], "right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT], "pass_bucket": [KEY_Q, KEY_E], "drop_bucket": [KEY_F], "rally": [KEY_R], "scores": [KEY_TAB],
		"pause": [KEY_ESCAPE, KEY_P], "attack": [KEY_SPACE, KEY_J], "block": [KEY_K, KEY_CTRL],
		"class_1": [KEY_1], "class_2": [KEY_2], "class_3": [KEY_3], "class_4": [KEY_4], "class_5": [KEY_5],
	}
	# Q is "left" only on AZERTY-like use: keep it for passing (the hint says Q).
	keys["left"] = [KEY_A, KEY_LEFT]
	for a in keys:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		for k in keys[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	var lmb := InputEventMouseButton.new()
	lmb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", lmb)
	var rmb := InputEventMouseButton.new()
	rmb.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("block", rmb)


# ---------------------------------------------------------------------------------------------
# Screens

func _clear_screen() -> void:
	if screen != null:
		screen.queue_free()
		screen = null


func _screen(width: float = 560.0) -> VBoxContainer:
	_clear_screen()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UI.theme
	ui_layer.add_child(root)
	screen = root
	var vp := get_viewport().get_visible_rect().size
	var panel := PanelContainer.new()
	var w := minf(width, vp.x - 24)
	panel.custom_minimum_size = Vector2(w, 0)
	panel.size = Vector2(w, vp.y - 24)
	panel.position = Vector2((vp.x - w) * 0.5, 12)
	root.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	scroll.add_child(v)
	return v


func show_title() -> void:
	_release_mouse()
	_clear_screen()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UI.theme
	ui_layer.add_child(root)
	screen = root
	var vp := get_viewport().get_visible_rect().size
	var narrow := vp.x < 700
	var panel := PanelContainer.new()
	var w := minf(400.0, vp.x - 24)
	panel.custom_minimum_size = Vector2(w, 0)
	panel.position = Vector2(12 if narrow else 40, 12 if narrow else 36)
	if narrow:
		panel.position.x = (vp.x - w) * 0.5
	root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(UI.arms_rect(Defs.BOLOGNA, 30, 38))
	var t := UI.title(I18n.t("title"), 38 if not narrow else 32)
	row.add_child(t)
	row.add_child(UI.arms_rect(Defs.MODENA, 30, 38))
	v.add_child(row)
	var st := UI.label(I18n.t("subtitle"), 20, UI.RED, UI.quote_font)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	var q := UI.label("Vorrei cantar quel memorando sdegno\nch’infiammò giá ne’ fieri petti umani\nun’infelice e vil Secchia di legno,\nche tolsero ai Petroni i Gemignani.", 14 if narrow else 15, Color(UI.INK, 0.85), UI.quote_font)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(q)
	var ref := UI.label("— Tassoni, La secchia rapita, I, 1", 12, Color(UI.INK, 0.6))
	ref.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ref)
	v.add_child(HSeparator.new())
	v.add_child(UI.button(I18n.t("play"), show_solo, 22))
	v.add_child(UI.button(I18n.t("online"), func(): online.open(""), 20))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for pair in [["history", show_history], ["reference", func(): show_reference()], ["achievements", show_achievements], ["options", show_options], ["credits", show_credits]]:
		var b := UI.button(I18n.t(pair[0]), pair[1], 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	v.add_child(grid)
	var lang := UI.button(I18n.t("language") + ": " + ("English" if I18n.lang == "it" else "Italiano"), func():
		I18n.lang = "en" if I18n.lang == "it" else "it"
		set_opt("lang", I18n.lang)
		_js("window.zapLang = '%s'; try { localStorage.setItem('zappolino.lang', '%s') } catch (e) {}" % [I18n.lang, I18n.lang])
		show_title(), 15)
	v.add_child(lang)
	if not audio.music.playing and opt("music", true):
		audio.set_music(true)


func show_solo() -> void:
	var v := _screen(620)
	v.add_child(UI.title(I18n.t("play"), 32))
	v.add_child(UI.label(I18n.t("mode"), 20, UI.RED, UI.title_font))
	var group := ButtonGroup.new()
	for m in Defs.MODE_ORDER:
		var b := CheckBox.new()
		b.button_group = group
		b.text = I18n.t("mode_" + m)
		b.add_theme_font_size_override("font_size", 19)
		b.button_pressed = solo["mode"] == m
		b.toggled.connect(func(on):
			if on:
				solo["mode"] = m
				if preset != "":
					rules = Rules.for_mode(preset, m)
				show_solo())
		v.add_child(b)
		if solo["mode"] == m:
			var d := UI.label(I18n.t("mode_" + m + "_d"), 15, Color(UI.INK, 0.85))
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(d)
	v.add_child(HSeparator.new())
	v.add_child(UI.label(I18n.t("team"), 20, UI.RED, UI.title_font))
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 10)
	for t in 2:
		var tb := Button.new()
		tb.text = " " + I18n.team_name(t)
		tb.icon = Models.arms_tex(t)
		tb.expand_icon = false
		tb.toggle_mode = true
		tb.button_pressed = solo["team"] == t
		tb.add_theme_font_size_override("font_size", 19)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func():
			solo["team"] = t
			show_solo())
		trow.add_child(tb)
	v.add_child(trow)
	v.add_child(UI.label(I18n.t("class"), 20, UI.RED, UI.title_font))
	var allowed := Rules.classes(rules)
	if not allowed.has(solo["cls"]):
		solo["cls"] = allowed[0]
	var cg := GridContainer.new()
	cg.columns = 3 if get_viewport().get_visible_rect().size.x > 560 else 2
	cg.add_theme_constant_override("h_separation", 6)
	cg.add_theme_constant_override("v_separation", 6)
	for c in allowed:
		var cb := Button.new()
		cb.text = I18n.cls_name(c)
		cb.toggle_mode = true
		cb.button_pressed = solo["cls"] == c
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.pressed.connect(func():
			solo["cls"] = c
			show_solo())
		cg.add_child(cb)
	v.add_child(cg)
	var cd := UI.label(I18n.t("cls_" + solo["cls"] + "_d"), 15, Color(UI.INK, 0.85))
	cd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(cd)
	v.add_child(HSeparator.new())
	_preset_row(v, func(): show_solo())
	var rb := UI.button(I18n.t("rules") + "…", func(): show_rules(show_solo), 17)
	v.add_child(rb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(UI.button(I18n.t("back"), show_title))
	var go := UI.button(I18n.t("start"), start_solo, 22)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(go)
	v.add_child(row)


func _preset_row(v: VBoxContainer, refresh: Callable, editable: bool = true) -> void:
	v.add_child(UI.label(I18n.t("preset") + ": " + I18n.t("preset_" + (preset if preset != "" else "custom")), 17, UI.INK, UI.title_font))
	if not editable:
		return
	var pg := HFlowContainer.new()
	pg.add_theme_constant_override("h_separation", 6)
	pg.add_theme_constant_override("v_separation", 6)
	for p in Rules.PRESET_ORDER:
		var b := Button.new()
		b.text = I18n.t("preset_" + p)
		b.toggle_mode = true
		b.button_pressed = preset == p
		b.pressed.connect(func():
			preset = p
			rules = Rules.for_mode(p, solo["mode"] if online.lobby_mode() == "" else online.lobby_mode())
			_save_rules()
			refresh.call())
		pg.add_child(b)
	v.add_child(pg)


func _save_rules() -> void:
	settings["rules"] = rules
	settings["preset"] = preset
	_save()


## The rules screen: every toggle on its own. read_only: the lobby's view for non-hosts.
func show_rules(back: Callable, read_only: bool = false, shown: Dictionary = {}) -> void:
	var r: Dictionary = shown if read_only else rules
	var v := _screen(640)
	v.add_child(UI.title(I18n.t("rules"), 30))
	if not read_only:
		_preset_row(v, func(): show_rules(back))
	var group := ""
	for d in Rules.DEFS:
		if d["group"] != group:
			group = d["group"]
			v.add_child(HSeparator.new())
			v.add_child(UI.label(I18n.t("group_" + group), 19, UI.RED, UI.title_font))
		var id: String = d["id"]
		var row := HBoxContainer.new()
		var l := UI.label(I18n.t("r_" + id), 16)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(l)
		match d["kind"]:
			"bool":
				var cb := CheckButton.new()
				cb.button_pressed = r[id]
				cb.disabled = read_only
				cb.toggled.connect(func(on):
					rules[id] = on
					rules = Rules.sanitize(rules)
					preset = Rules.preset_of_mode(rules, solo["mode"])
					_save_rules())
				row.add_child(cb)
			"int":
				var sb := SpinBox.new()
				sb.min_value = d["min"]
				sb.max_value = d["max"]
				sb.step = d["step"]
				sb.value = r[id]
				sb.editable = not read_only
				sb.value_changed.connect(func(val):
					rules[id] = int(val)
					preset = Rules.preset_of_mode(rules, solo["mode"])
					_save_rules())
				row.add_child(sb)
			"enum":
				var ob := OptionButton.new()
				for k in d["opts"].size():
					ob.add_item(I18n.t("r_%s_%d" % [id, k]), k)
				ob.selected = r[id]
				ob.disabled = read_only
				ob.item_selected.connect(func(k):
					rules[id] = k
					preset = Rules.preset_of_mode(rules, solo["mode"])
					_save_rules())
				row.add_child(ob)
		v.add_child(row)
	v.add_child(HSeparator.new())
	v.add_child(UI.button(I18n.t("back"), back))


func show_history() -> void:
	var v := _screen(760)
	v.add_child(UI.title(I18n.t("history"), 32))
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.add_theme_font_size_override("normal_font_size", 16)
	rt.add_theme_font_size_override("italics_font_size", 17)
	rt.add_theme_font_size_override("bold_font_size", 16)
	rt.text = History.text()
	rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(rt)
	v.add_child(UI.button(I18n.t("back"), show_title))


## The historical note (src/game/reference.gd): a page per section, the map with the old
## frontier, the sources; from the title or the pause menu (back: where "back" goes).
func show_reference(page: int = 0, back: Callable = show_title) -> void:
	var pages := Reference.pages()
	page = clampi(page, 0, pages.size() - 1)
	var v := _screen(720)
	v.add_child(UI.title(I18n.t("reference"), 30))
	var sub := UI.label(Reference.title(), 17, UI.RED, UI.quote_font)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)
	# The sections, as tabs that wrap on a phone.
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	for i in pages.size():
		var b := UI.button(pages[i][0], show_reference.bind(i, back), 14)
		b.disabled = i == page
		tabs.add_child(b)
	v.add_child(tabs)
	v.add_child(HSeparator.new())
	v.add_child(UI.title(pages[page][0], 24))
	if page == Reference.MAP_PAGE:
		v.add_child(Reference.MapView.new())
	var rt := RichTextLabel.new()
	rt.name = "ReferenceText"
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.add_theme_font_size_override("normal_font_size", 16)
	rt.add_theme_font_size_override("italics_font_size", 17)
	rt.add_theme_font_size_override("bold_font_size", 16)
	rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt.text = pages[page][1]
	var last := pages.size() - 1
	rt.meta_clicked.connect(func(meta: Variant):
		var m := str(meta)
		if m == "src":
			show_reference(last, back)
		elif m.begins_with("http"):
			OS.shell_open(m))
	v.add_child(rt)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	var pb := UI.button(I18n.t("prev"), show_reference.bind(page - 1, back), 16)
	pb.disabled = page == 0
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(pb)
	var nb := UI.button(I18n.t("next"), show_reference.bind(page + 1, back), 16)
	nb.disabled = page == last
	nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(nb)
	v.add_child(nav)
	v.add_child(UI.button(I18n.t("back"), back))


func show_credits() -> void:
	var v := _screen(640)
	v.add_child(UI.title(I18n.t("credits"), 30))
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.text = History.credits()
	v.add_child(rt)
	v.add_child(UI.button(I18n.t("back"), show_title))


func show_achievements() -> void:
	if not achievements.show_list():
		var v := _screen(560)
		v.add_child(UI.title(I18n.t("achievements"), 30))
		for a in Achievements.LIST:
			var l := UI.label("• " + (a[1] if I18n.lang == "it" else a[2]) + ": " + (a[3] if I18n.lang == "it" else a[4]), 15)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(l)
		v.add_child(UI.button(I18n.t("back"), show_title))


func show_options(back: Callable = show_title) -> void:
	var v := _screen(560)
	v.add_child(UI.title(I18n.t("options"), 30))
	for pair in [["music", "opt_music", true], ["sfx", "opt_sfx", true], ["quips", "opt_quips", true], ["minimap", "opt_minimap", true],
			["shadows", "opt_shadows", true], ["aim", "opt_aim", true], ["invert", "opt_invert", false]]:
		var row := HBoxContainer.new()
		var l := UI.label(I18n.t(pair[1]), 17)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var cb := CheckButton.new()
		cb.button_pressed = opt(pair[0], pair[2])
		var key: String = pair[0]
		cb.toggled.connect(func(on):
			set_opt(key, on)
			if key == "music":
				audio.set_music(on)
			if key == "sfx":
				audio.sfx_on = on
			if key == "minimap" and game != null and game.hud != null:
				game.hud.show_map = on)
		row.add_child(cb)
		v.add_child(row)
	var srow := HBoxContainer.new()
	var sl := UI.label(I18n.t("opt_sens"), 17)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srow.add_child(sl)
	var hs := HSlider.new()
	hs.min_value = 0.3
	hs.max_value = 2.5
	hs.step = 0.1
	hs.value = opt("sens", 1.0)
	hs.custom_minimum_size = Vector2(160, 0)
	hs.value_changed.connect(func(x): set_opt("sens", x))
	srow.add_child(hs)
	v.add_child(srow)
	var qrow := HBoxContainer.new()
	var ql := UI.label(I18n.t("opt_quality"), 17)
	ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qrow.add_child(ql)
	var ob := OptionButton.new()
	for k in 3:
		ob.add_item(["▪", "▪▪", "▪▪▪"][k], k)
	ob.selected = quality()
	ob.item_selected.connect(func(k): set_opt("detail", k))
	qrow.add_child(ob)
	v.add_child(qrow)
	v.add_child(UI.button(I18n.t("back"), back))


# ---------------------------------------------------------------------------------------------
# Matches

func _attract_start() -> void:
	if attract != null:
		return
	attract = Game.new()
	attract.app = self
	attract.audio = null
	add_child(attract)
	# ?attract=<mode> sets the title's match (for screenshots, with ?look=...).
	var m: String = params.get("attract", "secchia")
	attract.start_offline(m if Defs.MODES.has(m) else "secchia", Rules.defaults(), 0, "fante", "", true)


func _attract_stop() -> void:
	if attract != null:
		attract.queue_free()
		attract = null


func start_solo() -> void:
	settings["solo"] = solo
	_save()
	_clear_screen()
	_attract_stop()
	_end_game()
	game = Game.new()
	game.app = self
	game.audio = audio
	add_child(game)
	game.touch_mode = DisplayServer.is_touchscreen_available() and not params.has("desktop")
	game.ended.connect(_on_ended)
	game.start_offline(solo["mode"], rules, solo["team"], solo["cls"], opt("name", I18n.t("you")))
	audio.set_music(false)


func start_online_match(netbus, start: Dictionary) -> void:
	_clear_screen()
	_attract_stop()
	_end_game()
	game = Game.new()
	game.app = self
	game.audio = audio
	add_child(game)
	game.touch_mode = DisplayServer.is_touchscreen_available() and not params.has("desktop")
	game.ended.connect(_on_ended)
	game.start_online(netbus, start)
	audio.set_music(false)


func _end_game() -> void:
	if game != null:
		game.queue_free()
		game = null
	if pause_box != null:
		pause_box.queue_free()
		pause_box = null


func _release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func toggle_pause() -> void:
	if game == null:
		return
	if pause_box != null:
		pause_box.queue_free()
		pause_box = null
		if not game.online:
			game.paused = false
		return
	_release_mouse()
	if not game.online:
		game.paused = true
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UI.theme
	ui_layer.add_child(root)
	pause_box = root
	var panel := PanelContainer.new()
	var vp := get_viewport().get_visible_rect().size
	panel.position = Vector2(vp.x * 0.5 - 170, vp.y * 0.22)
	panel.custom_minimum_size = Vector2(340, 0)
	root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(UI.title(I18n.t("paused"), 30))
	var r := game.sim.rules
	var summary := UI.label(I18n.t("mode_" + game.mode) + " · " + I18n.t("preset_" + (Rules.preset_of_mode(r, game.mode) if Rules.preset_of_mode(r, game.mode) != "" else "custom")), 15)
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(summary)
	v.add_child(UI.button(I18n.t("resume"), toggle_pause, 20))
	v.add_child(UI.button(I18n.t("options"), func():
		pause_box.visible = false
		show_options(func():
			_clear_screen()
			pause_box.visible = true), 17))
	v.add_child(UI.button(I18n.t("reference"), func():
		pause_box.visible = false
		show_reference(0, func():
			_clear_screen()
			pause_box.visible = true), 17))
	v.add_child(UI.button(I18n.t("quit_match"), func():
		if game.online:
			online.leave()
		_end_game()
		_attract_start()
		show_title(), 17))


func _on_ended(info: Dictionary) -> void:
	_release_mouse()
	var v := _screen(480)
	var w: int = info["winner"]
	var mine: int = info["team"]
	var head := I18n.t("draw") if w < 0 else (I18n.t("win") if w == mine else (I18n.t("lose") if mine >= 0 else I18n.t("winner", [I18n.team_name(w)])))
	v.add_child(UI.title(head, 40))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.add_child(UI.arms_rect(Defs.BOLOGNA, 30, 38))
	row.add_child(UI.title("%d – %d" % [info["score"][0], info["score"][1]], 36))
	row.add_child(UI.arms_rect(Defs.MODENA, 30, 38))
	v.add_child(row)
	if info["why"] == "time" and info["mode"] != "secchia" and w == Defs.BOLOGNA:
		var l := UI.label(I18n.t("held"), 17)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var q := I18n.quote("end", RandomNumberGenerator.new())
	var ql := UI.label(q[0], 15, Color(UI.INK, 0.85), UI.quote_font)
	ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ql)
	var qr := UI.label("— " + q[1], 12, Color(UI.INK, 0.6))
	qr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(qr)
	if info["online"]:
		v.add_child(UI.button(I18n.t("on_leave"), func():
			online.leave()
			_end_game()
			_attract_start()
			show_title()))
		v.add_child(UI.button(I18n.t("again"), func():
			_end_game()
			_attract_start()
			online.back_to_lobby(), 20))
	else:
		v.add_child(UI.button(I18n.t("again"), start_solo, 20))
		v.add_child(UI.button(I18n.t("menu"), func():
			_end_game()
			_attract_start()
			show_title()))


# ---------------------------------------------------------------------------------------------
# Achievements, the page, the hook

func achieve(id: String) -> void:
	achievements.unlock(id)


func stat_add(stat: String, n: int) -> void:
	achievements.add(stat, n)


func _js(code: String) -> Variant:
	if OS.has_feature("web"):
		return JavaScriptBridge.eval(code, true)
	return null


func _url_params() -> Dictionary:
	var out := {}
	var q: Variant = _js("location.search")
	if typeof(q) != TYPE_STRING:
		for a in OS.get_cmdline_user_args():
			if a.contains("="):
				out[a.split("=")[0].trim_prefix("--")] = a.split("=")[1]
		return out
	for kv in String(q).trim_prefix("?").split("&", false):
		var p := kv.split("=")
		out[p[0].uri_decode()] = p[1].uri_decode() if p.size() > 1 else "1"
	return out


## For browser tests and curious players: window.__zap holds the state, as JSON.
func _hook() -> void:
	if params.has("perf"):
		print("fps %d process %.2f ms physics %.2f ms objects %d draw %d" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	if not OS.has_feature("web"):
		return
	var s := {"screen": "game" if game != null else "menu", "lang": I18n.lang, "fps": Engine.get_frames_per_second(),
		"process_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)}
	if game != null and game.sim != null:
		var sim := game.sim
		var me := game.me()
		s["mode"] = game.mode
		s["phase"] = sim.phase
		s["score"] = sim.score
		s["bucket"] = ["well", "carried", "dropped", "flying"][sim.b_state]
		s["carrier"] = sim.b_carrier
		s["winner"] = sim.winner
		s["fighters"] = sim.ids.size()
		s["online"] = game.online
		if me != null:
			s["me"] = {"id": me.id, "team": me.team, "cls": me.cls, "x": snappedf(me.pos.x, 0.1), "z": snappedf(me.pos.y, 0.1), "hp": me.hp, "down": me.down}
		s["bpos"] = [snappedf(sim.b_pos.x, 0.1), snappedf(sim.b_pos.y, 0.1)]
		s["tally"] = sim.tally
	s.merge(online.hook_state(), true)
	_js("window.__zap = " + JSON.stringify(s))
