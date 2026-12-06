class_name UI
## The look of menus and the HUD: parchment panels, ink borders, IM Fell for titles and Tassoni,
## Alegreya for reading (both SIL OFL).

const INK := Color(0.20, 0.12, 0.06)
const PARCH := Color(0.93, 0.87, 0.74)
const PARCH_DARK := Color(0.83, 0.74, 0.57)
const GOLD := Color(0.85, 0.62, 0.20)
const RED := Color(0.62, 0.12, 0.10)

static var body_font: Font
static var title_font: Font
static var quote_font: Font
static var theme: Theme


static func init() -> void:
	if theme != null:
		return
	body_font = load("res://assets/fonts/Alegreya.ttf")
	title_font = load("res://assets/fonts/IMFeENsc28P.ttf")
	quote_font = load("res://assets/fonts/IMFeENit28P.ttf")
	theme = Theme.new()
	theme.default_font = body_font
	theme.default_font_size = 18
	var panel := StyleBoxFlat.new()
	panel.bg_color = PARCH
	panel.border_color = INK
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(6)
	panel.set_content_margin_all(14)
	panel.shadow_color = Color(0, 0, 0, 0.35)
	panel.shadow_size = 6
	theme.set_stylebox("panel", "PanelContainer", panel)
	theme.set_stylebox("panel", "Panel", panel)
	for kind in ["normal", "hover", "pressed", "focus", "disabled"]:
		var b := StyleBoxFlat.new()
		b.bg_color = {"normal": PARCH_DARK, "hover": Color(0.95, 0.82, 0.55), "pressed": GOLD, "focus": Color(0.95, 0.82, 0.55), "disabled": Color(0.7, 0.66, 0.58)}[kind]
		b.border_color = INK
		b.set_border_width_all(2)
		b.set_corner_radius_all(5)
		b.content_margin_left = 14
		b.content_margin_right = 14
		b.content_margin_top = 7
		b.content_margin_bottom = 7
		theme.set_stylebox(kind, "Button", b)
		theme.set_stylebox(kind, "OptionButton", b)
	for c in ["Button", "OptionButton", "Label", "CheckButton", "CheckBox", "LineEdit", "SpinBox", "RichTextLabel"]:
		theme.set_color("font_color", c, INK)
	theme.set_color("font_hover_color", "Button", INK)
	theme.set_color("font_pressed_color", "Button", INK)
	theme.set_color("font_focus_color", "Button", INK)
	theme.set_color("default_color", "RichTextLabel", INK)
	theme.set_color("font_color", "CheckButton", INK)
	theme.set_color("font_hover_color", "CheckButton", INK)
	theme.set_color("font_pressed_color", "CheckButton", INK)
	theme.set_color("font_hover_pressed_color", "CheckButton", INK)
	var le := StyleBoxFlat.new()
	le.bg_color = Color(1, 0.97, 0.9)
	le.border_color = INK
	le.set_border_width_all(1)
	le.set_content_margin_all(6)
	theme.set_stylebox("normal", "LineEdit", le)
	theme.set_stylebox("focus", "LineEdit", le)
	var sep := StyleBoxLine.new()
	sep.color = Color(INK, 0.4)
	theme.set_stylebox("separator", "HSeparator", sep)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(INK, 0.25)
	sb.set_corner_radius_all(4)
	theme.set_stylebox("scroll", "VScrollBar", sb)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(INK, 0.6)
	grab.set_corner_radius_all(4)
	theme.set_stylebox("grabber", "VScrollBar", grab)
	theme.set_stylebox("grabber_highlight", "VScrollBar", grab)
	theme.set_stylebox("grabber_pressed", "VScrollBar", grab)
	theme.set_font("normal_font", "RichTextLabel", body_font)
	theme.set_font("italics_font", "RichTextLabel", quote_font)
	theme.set_font("bold_font", "RichTextLabel", body_font)


static func label(text: String, size: int = 18, color: Color = INK, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font != null:
		l.add_theme_font_override("font", font)
	return l


static func title(text: String, size: int = 40) -> Label:
	var l := label(text, size, INK, title_font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func button(text: String, cb: Callable, size: int = 19) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(cb)
	b.focus_mode = Control.FOCUS_ALL
	return b


## White text with a dark outline, for over the 3D view.
static func hud_label(text: String, size: int, color: Color = Color(1, 0.97, 0.9), font: Font = null) -> Label:
	var l := label(text, size, color, font)
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.03, 0.95))
	l.add_theme_constant_override("outline_size", maxi(4, size / 4))
	return l


static func arms_rect(team: int, w: float = 26, h: float = 32) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Models.arms_tex(team)
	t.custom_minimum_size = Vector2(w, h)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	return t
