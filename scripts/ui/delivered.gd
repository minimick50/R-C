class_name Delivered
extends Control
## A mission done: a parcel label with its name and what it paid slides in at the top, and a rubber stamp comes down on it. It is in nobody's way, and
## several of them wait for one another.

const SIZE := Vector2(560, 142)
const PAPER := Color(0.96, 0.925, 0.845)
const INK := Color(0.1, 0.14, 0.22)
const STAMP := Color(0.83, 0.2, 0.13)
const STAY := 3.6

var _queue: Array = []
var _title := ""
var _pay: Array = []             # [what it says, its colour]
var _t := -1.0
var _hit := false

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	visible = false

func add(title: String, reward: Dictionary) -> void:
	var pay := []
	if reward.get("credits", 0) > 0:
		pay.append(["+%d credits" % reward["credits"], Color(0.72, 0.42, 0.03)])
	if reward.get("xp", 0) > 0:
		pay.append(["+%d XP" % reward["xp"], Color(0.05, 0.42, 0.55)])
	_queue.append([title, pay])
	if _t < 0.0:
		_next()

func _next() -> void:
	if _queue.is_empty():
		_t = -1.0
		visible = false
		return
	var it: Array = _queue.pop_front()
	_title = it[0]
	_pay = it[1]
	_t = 0.0
	_hit = false
	visible = true

func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += minf(delta, 0.05)
	if not _hit and _t >= 0.72:
		_hit = true
		Sfx.play("slam_heavy", -11.0, 1.7)
	if _t > STAY + 0.35:
		_next()
	queue_redraw()

func _draw() -> void:
	if _t < 0.0:
		return
	# In from above with a little bounce, and away the same way
	var k := clampf(_t / 0.42, 0.0, 1.0)
	var come := 1.0 + 2.4 * pow(k - 1.0, 3.0) + 1.4 * pow(k - 1.0, 2.0)
	var go := clampf((_t - STAY) / 0.35, 0.0, 1.0)
	var y := lerpf(-SIZE.y - 130.0, 0.0, come) - go * go * (SIZE.y + 130.0)
	var knock := exp(-maxf(_t - 0.72, 0.0) * 11.0) * (1.0 if _hit else 0.0)
	var mid := SIZE * 0.5
	var turn := -0.012 + 0.05 * knock * cos((_t - 0.72) * 38.0)
	draw_set_transform(mid + Vector2(0, y + knock * 5.0), turn, Vector2.ONE)
	var card := Rect2(-mid, SIZE)
	draw_rect(Rect2(card.position + Vector2(5, 8), card.size), Color(0, 0, 0, 0.3))
	draw_rect(card, PAPER)
	# Airmail edging along the top and the bottom
	for edge in [card.position.y, card.end.y - 9.0]:
		var x := card.position.x
		var i := 0
		while x < card.end.x:
			var a := maxf(x, card.position.x)
			var b := minf(x + 15.0, card.end.x)
			var c := minf(x + 20.0, card.end.x)
			draw_colored_polygon(PackedVector2Array([Vector2(minf(a + 5.0, card.end.x), edge), Vector2(c, edge), Vector2(b, edge + 9.0),
				Vector2(a, edge + 9.0)]), STAMP.lightened(0.08) if i % 2 == 0
				else Color(0.16, 0.36, 0.66))
			x += 26.0
			i += 1
	var left := card.position.x + 26.0
	draw_string(UI.bold_font, Vector2(left, -34), "MISSION COMPLETE", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(INK, 0.62))
	var tall := 38
	while tall > 20 and UI.title_font.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x > SIZE.x - 200.0:
		tall -= 1
	draw_string(UI.title_font, Vector2(left, 6), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, INK)
	draw_line(Vector2(left, 17), Vector2(card.end.x - 176.0, 17), Color(INK, 0.22), 1.5)
	var at := left
	for p in _pay:
		draw_string(UI.bold_font, Vector2(at, 45), p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, p[1])
		at += UI.bold_font.get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 26.0
	_stamp(mid + Vector2(0, y + knock * 5.0), turn, card)

## Down it comes, and leaves its mark.
func _stamp(centre: Vector2, turn: float, card: Rect2) -> void:
	var k := clampf((_t - 0.58) / 0.14, 0.0, 1.0)
	if k <= 0.0:
		return
	var big := lerpf(2.6, 1.0, k * k)
	mark(self, centre + Vector2(card.end.x - 92.0, 0).rotated(turn), turn - 0.24, big, lerpf(0.15, 0.86, k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## The mark of the rubber stamp on any piece of paper.
static func mark(c: Control, where: Vector2, turn: float, big: float, strong: float) -> void:
	var ink := Color(STAMP, strong)
	c.draw_set_transform(where, turn, Vector2.ONE * big)
	c.draw_arc(Vector2.ZERO, 58.0, 0.0, TAU, 60, ink, 4.0, true)
	c.draw_arc(Vector2.ZERO, 49.0, 0.0, TAU, 60, ink, 1.8, true)
	c.draw_rect(Rect2(-74, -16, 148, 32), PAPER)
	c.draw_rect(Rect2(-74, -16, 148, 32), ink, false, 3.0)
	var w := UI.title_font.get_string_size("DELIVERED", HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	c.draw_string(UI.title_font, Vector2(-w * 0.5, 9), "DELIVERED", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, ink)
	for side in [-1.0, 1.0]:
		for i in 3:
			var q := Vector2((i - 1) * 15.0, side * 32.0)
			var star := PackedVector2Array()
			for n in 10:
				star.append(q + Vector2.UP.rotated(n * TAU / 10.0) * (5.5 if n % 2 == 0 else 2.4))
			c.draw_colored_polygon(star, ink)
