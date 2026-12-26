class_name Finale
extends CanvasLayer
## The end of the game: the family photo, a postcard from every world with what has become of it, the thanks, and THE END. Any key goes on to the next
## card, escape to the end. After that the level puts its last panel on top.

signal over

const CARDS := [
	["verdance", "Mossgate", "There is ivy on the Excavator. Kito is teaching it to dig ponds."],
	["halcyon", "Port Halcyon", "Rook dropped the toll booths off the edge, one by one. He says he can still hear them falling."],
	["tessaly", "Tessaly", "The heating works. Everybody complains that it is too warm now, and nobody means it."],
	["solenne", "Solenne", "Zara's letters go by paper plane these days. They arrive folded, but they arrive."],
	["embrys", "Embrys", "Magmaw comes up every morning to look at the town, and goes back down. Neeko waves."],
	["oriel", "Oriel", "The colossus stood up. It is being very careful about where it puts its feet."],
	["kaldra", "Kaldra", "The Forge Titan is casting again. Lanes, mostly. Now and then a kettle."],
	["meridian", "Meridian", "The Lantern burns all night, and people keep walking towards it. That was always the idea."],
	["seren", "Seren", "The garden is in flower. The Keepers would like it known that it is not finished."],
	["haven", "Haven Falls", "Vega Courier Co. is hiring. Nana Vega does the interviews. Bring biscuits."],
	["vesper", "Vesper", "Hollis writes the log every hour. 'Clear.' 'Clear.' 'Clear.' She underlines it."],
	["farthing", "Farthing", "The last post went out. The next morning, so did the first."],
	["jubilee", "Jubilee", "Dandy Fairweather runs a funfair. That is all he runs. Korr still has the balloon."],
]
const THANKS := [
	["JAX AND PIP ADVENTURES", 54], ["", 12],
	["Made with the Godot Engine", 23], ["Sound effects: recordings given away by many kind people", 23],
	["Lettering: Lilita One, Barlow Semi Condensed, Atkinson Hyperlegible", 23],
	["Icons: Phosphor.  Sparks and smoke: Kenney", 23], ["", 18],
	["And you, courier.", 34], ["Thank you for carrying it all this way.", 25],
]
const PHOTO_FOR := 6.0
const CARD_FOR := 5.2
const THANKS_FOR := 9.0

class Pile extends Control:
	var f: CanvasLayer
	func _draw() -> void:
		f.paint(self)

var _pile: Pile
var _photo: Texture2D
var _pics: Array[Texture2D] = []
var _at := 0                     # 0 the photo, then the cards, then the thanks, then the end
var _t := 0.0
var _all := 0.0
var _done := false

static func play(level: Node, photo: Texture2D) -> Finale:
	var f := Finale.new()
	f._photo = photo
	f.layer = 45
	level.add_child(f)
	return f

func _ready() -> void:
	for c in CARDS:
		_pics.append(load("res://assets/postcards/%s.jpg" % c[0]))
	_pile = Pile.new()
	_pile.f = self
	_pile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pile)
	Sfx.set_music("home")
	# Nobody sees the level behind it
	get_viewport().disable_3d = true

func _exit_tree() -> void:
	get_viewport().disable_3d = false

func _long() -> float:
	return PHOTO_FOR if _at == 0 else (CARD_FOR if _at <= CARDS.size() else THANKS_FOR)

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_all += delta
	_t += delta
	if not _done and _t > _long():
		_next()
	_pile.queue_redraw()

func _next() -> void:
	_at += 1
	_t = 0.0
	if _at <= CARDS.size():
		Sfx.play("ui_open", -10.0, 0.8)
	if _at > CARDS.size() + 1:
		_done = true
		over.emit()

func _input(event: InputEvent) -> void:
	if _done or not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("pause"):
		_at = CARDS.size() + 1
		_next()
	elif _t > 0.35:
		_next()

func paint(c: Control) -> void:
	var size := c.size
	var k := size.y / 720.0
	c.draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.06, 0.11))
	_stars(c, size)
	var wide := size.x / k
	# The cards lie on one another as they came, the newest on top
	var last := mini(_at, CARDS.size())
	var gone := 0.0 if _at <= CARDS.size() else smoothstep(0.0, 0.8, _t if _at == CARDS.size() + 1 else 9.0)
	for i in range(maxi(0, last - 4), last + 1):
		var fresh := i == _at
		var come := 1.0 - pow(1.0 - clampf(_t / 0.55, 0.0, 1.0), 3.0) if fresh else 1.0
		var tilt := [0.03, -0.045, 0.038, -0.028, 0.05, -0.036, 0.022][i % 7] as float
		var spot := Vector2(420.0 + [0, 9, -12, 6, -7][i % 5], 352.0 + [0, -8, 6, 10, -5][(i * 3) % 5])
		if i == 0 and _at == 0:
			spot = Vector2(wide * 0.5, 350.0)
		elif i == 0:
			spot = Vector2(wide * 0.5, 350.0).lerp(spot, smoothstep(0.0, 0.7, _t if _at == 1 else 9.0))
		spot = spot.lerp(Vector2(-560.0, spot.y), gone)
		spot += Vector2(0, 640.0) * (1.0 - come)
		card(c, k, spot, tilt + 0.16 * (1.0 - come), 1.12 if i == 0 and _at == 0 else 1.0, _photo if i == 0 else _pics[i - 1],
			"Jubilee, ten past eight" if i == 0 else "",
			1.0 if fresh or i == last else 0.72)
	if _at >= 1 and _at <= CARDS.size():
		var a := smoothstep(0.3, 0.75, _t) * (1.0 - smoothstep(_long() - 0.35, _long(), _t))
		var left := 806.0
		_line(c, k, Vector2(left, 300), CARDS[_at - 1][1], 50, Color(UI.CREAM, a), UI.title_font)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)
		c.draw_rect(Rect2(left, 316, 120.0 * smoothstep(0.3, 0.9, _t), 4), Color(UI.ORANGE, a))
		c.draw_multiline_string(UI.label_font, Vector2(left, 356), CARDS[_at - 1][2], HORIZONTAL_ALIGNMENT_LEFT, wide - left - 60.0, 27, -1,
			Color(UI.CREAM, a * 0.9))
	elif _at == CARDS.size() + 1:
		var y := 190.0
		for i in THANKS.size():
			var a := smoothstep(0.7 + i * 0.32, 1.3 + i * 0.32, _t) * (1.0 - smoothstep(_long() - 0.8, _long(), _t))
			var big: int = THANKS[i][1]
			y += big * 1.42
			if THANKS[i][0] != "":
				var font: Font = UI.title_font if big > 30 else UI.label_font
				var w := font.get_string_size(THANKS[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
				_line(c, k, Vector2((wide - w) * 0.5, y), THANKS[i][0], big, Color(UI.ORANGE if i == 0 else UI.CREAM, a), font)
	if not _done:
		_line(c, k, Vector2(wide - 268.0, 694), "any key: next     %s: skip" % UI.key("pause"), 17,
			Color(UI.MUTED, 0.75 * smoothstep(2.0, 3.0, _all)), UI.label_font)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _line(c: Control, k: float, at: Vector2, text: String, big: int, tint: Color, font: Font) -> void:
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)
	c.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, tint)

## A photograph with a white edge, broader at the bottom.
static func card(c: Control, k: float, at: Vector2, tilt: float, much: float, pic: Texture2D, note: String, light: float) -> void:
	c.draw_set_transform(at * k, tilt, Vector2.ONE * k * much)
	var half := Vector2(338.0, 214.0)
	c.draw_rect(Rect2(-half + Vector2(8, 12), half * 2.0), Color(0, 0, 0, 0.35))
	c.draw_rect(Rect2(-half, half * 2.0), Color(0.97, 0.955, 0.92) * Color(light, light, light, 1.0))
	if pic:
		c.draw_texture_rect(pic, Rect2(-320.0, -196.0, 640.0, 360.0), false, Color(light, light, light))
	if note != "":
		var w := UI.title_font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		c.draw_string(UI.title_font, Vector2(-w * 0.5, 198.0), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.16, 0.2, 0.3))

func _stars(c: Control, size: Vector2) -> void:
	for i in 130:
		var h := hash(i * 7919 + 13)
		var x := fposmod(float(h % 9973) / 9973.0 * size.x - _all * (2.0 + float(h % 7)), size.x)
		var y := float((h / 9973) % 7919) / 7919.0 * size.y
		var twinkle := 0.45 + 0.55 * sin(_all * (0.6 + float(h % 5) * 0.23) + float(h % 63))
		c.draw_circle(Vector2(x, y), 0.8 + float(h % 3) * 0.55, Color(0.8, 0.88, 1.0, 0.22 + 0.4 * maxf(twinkle, 0.0)))
