class_name UI
extends RefCounted
## The interface's look: Vega Courier Co. stationery. Navy card, orange stamp ink, cream paper, rounded corners.

const NAVY := Color(0.05, 0.09, 0.15)
const PANEL := Color(0.05, 0.09, 0.15, 0.82)
const ORANGE := Color(1.0, 0.55, 0.16)
const CREAM := Color(0.98, 0.95, 0.88)
const CYAN := Color(0.4, 0.93, 1.0)
const MUTED := Color(0.62, 0.7, 0.78)
const GOLD := Color(1.0, 0.8, 0.32)
const RED := Color(1.0, 0.36, 0.28)
const GREEN := Color(0.42, 0.95, 0.55)

static var title_font: Font
static var label_font: Font
static var bold_font: Font
static var body_font: Font
static var using_pad := false
static var _icons := {}

static func setup() -> void:
	if title_font != null:
		return
	title_font = load("res://assets/ui/fonts/LilitaOne-Regular.ttf")
	label_font = load("res://assets/ui/fonts/BarlowSemiCondensed-SemiBold.ttf")
	bold_font = load("res://assets/ui/fonts/BarlowSemiCondensed-Bold.ttf")
	var v := FontVariation.new()
	v.base_font = load("res://assets/ui/fonts/Atkinson.ttf")
	v.variation_opentype = {"wght": 480}
	body_font = v
	ThemeDB.fallback_font = label_font
	var t := ThemeDB.get_project_theme()
	if t == null:
		t = ThemeDB.get_default_theme()
	_fill(t)

static func box(bg: Color, radius := 10, pad := Vector2(18, 10), border := Color(0, 0, 0, 0), width := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.corner_detail = 6
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	if width > 0:
		s.border_color = border
		s.set_border_width_all(width)
	return s

static func _fill(t: Theme) -> void:
	t.default_font = label_font
	t.set_font("font", "Button", bold_font)
	t.set_font("normal_font", "RichTextLabel", body_font)
	t.set_font("bold_font", "RichTextLabel", bold_font)
	t.set_stylebox("normal", "Button", box(Color(0.12, 0.18, 0.27, 0.95), 10, Vector2(20, 8)))
	t.set_stylebox("hover", "Button", box(Color(0.2, 0.29, 0.42), 10, Vector2(20, 8), ORANGE, 2))
	t.set_stylebox("pressed", "Button", box(ORANGE.darkened(0.15), 10, Vector2(20, 8)))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), 10, Vector2(20, 8), ORANGE, 3))
	t.set_stylebox("disabled", "Button", box(Color(0.1, 0.13, 0.18, 0.7), 10, Vector2(20, 8)))
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", NAVY)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.5, 0.56))
	t.set_color("font_color", "Label", CREAM)
	t.set_stylebox("slider", "HSlider", box(Color(0.02, 0.04, 0.07), 5, Vector2(4, 5)))
	t.set_stylebox("grabber_area", "HSlider", box(ORANGE, 5, Vector2(4, 5)))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(GOLD, 5, Vector2(4, 5)))

static func icon(name: String) -> Texture2D:
	if not _icons.has(name):
		var p := "res://assets/ui/icons/" + name
		_icons[name] = load(p + (".png" if name.begins_with("gun_") else ".svg"))
	return _icons[name]

## What to press for an action, on whichever device was used last.
static func key(action: String) -> String:
	if using_pad:
		return {"interact": "Y", "jump": "A", "melee": "X", "dodge": "B", "tether": "R3", "uplink": "LEFT", "postmark": "RIGHT",
			"journal": "BACK", "map": "UP", "pause": "START", "fire": "RT", "aim": "LT"}.get(action, "?")
	return {"interact": "E", "jump": "SPACE", "melee": "F", "dodge": "Q", "tether": "G", "uplink": "H", "postmark": "T", "journal": "J",
		"map": "M", "pause": "ESC", "fire": "LMB", "aim": "RMB"}.get(action, "?")

static func label(text: String, size: int, color := CREAM, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	return l

static func image(name: String, size: Vector2, color := Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = icon(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = size
	t.modulate = color
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
