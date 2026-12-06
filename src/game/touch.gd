class_name TouchControls
extends Control
## Phone controls: a stick where the left thumb lands, the right half drags the view, and big
## buttons (strike, block, run, pass, drop, rally) shown only when they do something.

signal pressed(action: String)

var stick := Vector2.ZERO
var look := Vector2.ZERO
var held := {}
var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _look_id := -1
var _look_last := Vector2.ZERO
var buttons := {}
var _btn_touch := {}
const R := 70.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for a in ["attack", "block", "sprint", "pass", "drop", "rally"]:
		var b := Button.new()
		b.text = I18n.t("btn_" + a)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_theme_font_size_override("font_size", 15 if a != "attack" else 18)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.15, 0.1, 0.06, 0.55) if a != "attack" else Color(0.55, 0.15, 0.1, 0.7)
		sb.set_corner_radius_all(60)
		sb.border_color = Color(1, 0.9, 0.7, 0.6)
		sb.set_border_width_all(2)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		add_child(b)
		buttons[a] = b
	_layout.call_deferred()
	resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)


func _layout() -> void:
	var vs := get_viewport_rect().size
	var w := vs.x
	var hh := vs.y
	var big := clampf(w * 0.2, 78, 110)
	var small := big * 0.68
	var place := func(a: String, cx: float, cy: float, s: float) -> void:
		var b: Button = buttons[a]
		b.size = Vector2(s, s)
		b.position = Vector2(cx - s * 0.5, cy - s * 0.5)
	place.call("attack", w - big * 0.75, hh - big * 0.8, big)
	place.call("block", w - big * 1.75, hh - big * 0.55, small)
	place.call("sprint", w - big * 0.6, hh - big * 1.85, small)
	place.call("pass", w - big * 1.6, hh - big * 1.55, small)
	place.call("drop", w - big * 2.55, hh - big * 0.55, small)
	place.call("rally", w - big * 1.6, hh - big * 1.55, small)


func show_buttons(state: Dictionary) -> void:
	for a in buttons:
		buttons[a].visible = state.get(a, true)


func _hit_button(p: Vector2) -> String:
	for a in buttons:
		var b: Button = buttons[a]
		if b.visible and Rect2(b.position, b.size).grow(6).has_point(p):
			return a
	return ""


func _input(ev: InputEvent) -> void:
	if not visible:
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			var a := _hit_button(ev.position)
			if a != "":
				_btn_touch[ev.index] = a
				held[a] = true
				pressed.emit(a)
				buttons[a].modulate = Color(1.3, 1.2, 1.0)
			elif ev.position.x < get_viewport_rect().size.x * 0.45 and _stick_id < 0:
				_stick_id = ev.index
				_stick_origin = ev.position
				_stick_pos = ev.position
			elif _look_id < 0:
				_look_id = ev.index
				_look_last = ev.position
		else:
			if _btn_touch.has(ev.index):
				var a: String = _btn_touch[ev.index]
				held.erase(a)
				buttons[a].modulate = Color.WHITE
				_btn_touch.erase(ev.index)
			if ev.index == _stick_id:
				_stick_id = -1
				stick = Vector2.ZERO
			if ev.index == _look_id:
				_look_id = -1
		queue_redraw()
	elif ev is InputEventScreenDrag:
		if ev.index == _stick_id:
			_stick_pos = ev.position
			var d: Vector2 = (_stick_pos - _stick_origin)
			stick = d.limit_length(R) / R
			queue_redraw()
		elif ev.index == _look_id:
			look += ev.position - _look_last
			_look_last = ev.position


func take_look() -> Vector2:
	var l := look
	look = Vector2.ZERO
	return l


func _draw() -> void:
	if _stick_id >= 0:
		draw_circle(_stick_origin, R, Color(1, 0.95, 0.85, 0.15))
		draw_arc(_stick_origin, R, 0, TAU, 40, Color(1, 0.95, 0.85, 0.5), 2.0)
		draw_circle(_stick_origin + stick * R, 26, Color(1, 0.95, 0.85, 0.55))
	else:
		var p := Vector2(110, get_viewport_rect().size.y - 110)
		draw_arc(p, R * 0.8, 0, TAU, 40, Color(1, 0.95, 0.85, 0.25), 2.0)
