class_name SpaceHud
extends CanvasLayer
## The Tuppence's instruments: crosshair and lead marks, target brackets, arrows to what is off screen, a scanner, shields,
## hull, boost and missiles, plus the mission docket and the radio.

const SPEAKERS := {"Jax": Color(1.0, 0.62, 0.3), "Pip": Color(0.45, 0.92, 1.0), "Korr": Color(0.98, 0.78, 0.3),
	"Ilsa": Color(0.7, 0.95, 0.6), "Rina": Color(1.0, 0.6, 0.75), "Doris": Color(1.0, 0.85, 0.6), "Sable": Color(1.0, 0.4, 0.4),
	"Hollis": Color(0.75, 0.88, 1.0)}

var space: SpaceFlight
var canvas: Control
var white := 0.0
var black := 1.0
var warn := 0.0
var kill := 0.0
var lost := false

var _black_now := 1.0
var _title := ""
var _title_t := 0.0
var _alert := ""
var _alert_t := 0.0
var _who := ""
var _line := ""
var _shown := 0.0
var _report: Array = []
var _hits: Array = []         # [direction from, time]
var _fade_to := -1.0
var _fade_time := 1.0

func _ready() -> void:
	layer = 5
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	canvas.draw.connect(_draw_all)
	black = 0.0

func title(t: String) -> void:
	_title = t
	_title_t = 4.2

func alert(t: String) -> void:
	_alert = t
	_alert_t = 1.8

func speech(who: String, line: String) -> void:
	if who == _who and line == _line:
		return
	_who = who
	_line = line
	_shown = 0.0

func report(lines: Array) -> void:
	_report = lines

func hit_from(at: Vector3) -> void:
	_hits.append([at, 1.0])

func fade(to: float, time: float) -> void:
	_fade_to = to
	_fade_time = time

func _process(delta: float) -> void:
	white = maxf(0.0, white - delta * 1.5)
	warn = maxf(0.0, warn - delta)
	kill = maxf(0.0, kill - delta * 2.5)
	_title_t -= delta
	_alert_t -= delta
	_shown += delta * 55.0
	var to := black if _fade_to < 0.0 else _fade_to
	_black_now = move_toward(_black_now, to, delta / (_fade_time if _fade_to >= 0.0 else 0.8))
	for h in _hits.duplicate():
		h[1] -= delta * 1.6
		if h[1] <= 0.0:
			_hits.erase(h)
	canvas.queue_redraw()

func _on_screen(p: Vector3) -> Vector2:
	return space.cam.unproject_position(p) if not space.cam.is_position_behind(p) else Vector2.INF

func _str(at: Vector2, text: String, size: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, font: Font = null) -> void:
	var f := font if font else UI.bold_font
	canvas.draw_string_outline(f, at, text, align, w, size, 6, Color(0, 0, 0, 0.7 * c.a))
	canvas.draw_string(f, at, text, align, w, size, c)

func _draw_all() -> void:
	var s := canvas.size
	if space.state in ["fly", "jump"]:
		_draw_rush(s)
	if space.state == "fly":
		_draw_post(s)
		_draw_targets(s)
		_draw_aim(s)
		_draw_gauges(s)
		_draw_scanner(s)
		_draw_docket(s)
		_draw_boss(s)
		_draw_hits(s)
	_draw_words(s)
	if space.hit_flash > 0.0:
		var c := Color(1.0, 0.2, 0.12, space.hit_flash * (0.22 if space.shield <= 0.0 else 0.08))
		if space.shield > 0.0:
			c = Color(0.3, 0.7, 1.0, space.hit_flash * 0.12)
		canvas.draw_rect(Rect2(Vector2.ZERO, s), c)
	if white > 0.0:
		canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0.92, 0.97, 1.0, clampf(white, 0.0, 1.0)))
	if _black_now > 0.0:
		canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, _black_now))

## Lines at the edges of sight when she is really moving.
func _draw_rush(s: Vector2) -> void:
	var k := clampf((space.vel.length() - 105.0) / 90.0, 0.0, 1.0)
	if k <= 0.02 or Game.shake_scale <= 0.0:
		return
	var c := s * 0.5
	var far := s.length() * 0.52
	for i in 34:
		var a := randf() * TAU
		var d := Vector2(cos(a), sin(a) * 0.8)
		var from := far * randf_range(0.62, 0.9)
		canvas.draw_line(c + d * from, c + d * (from + far * randf_range(0.08, 0.3)), Color(0.8, 0.92, 1.0, k * randf_range(0.04, 0.2)),
			randf_range(1.0, 2.5), true)

## Lost letters: a small gold envelope over each one that is near, or that is anywhere if there is nothing else to do.
func _draw_post(s: Vector2) -> void:
	for t in space.post:
		if t["got"]:
			continue
		var d := (t["at"] as Vector3).distance_to(space.ship_pos())
		var p := _on_screen(t["at"])
		if d > 650.0 or p == Vector2.INF or not Rect2(Vector2.ZERO, s).grow(-30).has_point(p):
			continue
		var c := Color(UI.GOLD, clampf(1.5 - d / 480.0, 0.25, 0.95))
		var q := p + Vector2(0, -26 - clampf(2000.0 / d, 0.0, 40.0))
		canvas.draw_rect(Rect2(q - Vector2(12, 8), Vector2(24, 16)), Color(0.1, 0.07, 0.02, c.a * 0.75))
		canvas.draw_rect(Rect2(q - Vector2(12, 8), Vector2(24, 16)), c, false, 2.0)
		canvas.draw_polyline(PackedVector2Array([q + Vector2(-12, -8), q + Vector2(0, 2), q + Vector2(12, -8)]), c, 2.0, true)
		if d < 400.0:
			_str(q + Vector2(-40, -14), "%dm" % int(d), 13, c, HORIZONTAL_ALIGNMENT_CENTER, 80)

func _draw_aim(s: Vector2) -> void:
	var at := _on_screen(space.aim_point())
	var nose := _on_screen(space.ship_pos() + space.forward() * 460.0)
	if at == Vector2.INF:
		return
	if nose == Vector2.INF:
		nose = at
	if nose.distance_to(at) > 26.0:
		canvas.draw_arc(nose, 6.0, 0, TAU, 16, Color(UI.CREAM, 0.55), 2.0, true)
		canvas.draw_line(nose + (at - nose).normalized() * 6.0, at + (nose - at).normalized() * 22.0, Color(UI.CREAM, 0.14), 2.0, true)
	var c := UI.CREAM.lerp(Color(1.0, 0.45, 0.3), space.crosshair_hit)
	var r := 17.0 + space.crosshair_hit * 5.0
	for k in 4:
		var a := k * PI * 0.5 + PI * 0.25
		canvas.draw_arc(at, r, a - 0.45, a + 0.45, 10, c, 3.0, true)
	canvas.draw_circle(at, 2.5, c)
	if kill > 0.0:
		for k in 4:
			var d := Vector2.from_angle(k * PI * 0.5 + PI * 0.25)
			canvas.draw_line(at + d * (24.0 + 14.0 * (1.0 - kill)), at + d * (36.0 + 14.0 * (1.0 - kill)), Color(1.0, 0.5, 0.3, kill), 4.0)
	if Input.is_action_pressed("aim"):
		canvas.draw_arc(at, 95.0, 0, TAU, 48, Color(0.5, 0.95, 1.0, 0.25), 2.0, true)
	if warn > 0.0 and int(space.clock * 9.0) % 2 == 0:
		_str(Vector2(0, s.y * 0.68), "ROLL!  (%s)" % UI.key("jump"), 26, Color(1.0, 0.45, 0.3), HORIZONTAL_ALIGNMENT_CENTER, s.x)
	if lost:
		_str(Vector2(0, s.y * 0.3), "NOTHING OUT HERE: TURNING BACK", 24, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER, s.x)

func _bracket(p: Vector2, r: float, c: Color) -> void:
	for k in 4:
		var d := Vector2(-1 if k % 2 == 0 else 1, -1 if k < 2 else 1)
		var q := p + d * r
		var l := maxf(6.0, r * 0.38)
		canvas.draw_line(q, q - Vector2(d.x * l, 0), c, 2.5)
		canvas.draw_line(q, q - Vector2(0, d.y * l), c, 2.5)

func _arrow(p: Vector3, c: Color, s: Vector2, big := false) -> void:
	var l := space.cam.global_transform.affine_inverse() * p
	var d := Vector2(l.x, -l.y)
	if d.length() < 0.001:
		d = Vector2.DOWN
	d = d.normalized()
	var at := s * 0.5 + Vector2(d.x * s.x * 0.36, d.y * s.y * 0.38)
	var n := Vector2(-d.y, d.x)
	var k := 15.0 if big else 10.0
	canvas.draw_colored_polygon(PackedVector2Array([at + d * k, at - d * k * 0.5 + n * k * 0.7, at - d * k * 0.5 - n * k * 0.7]), c)

func _draw_targets(s: Vector2) -> void:
	var red := Color(1.0, 0.42, 0.3)
	var here := space.ship_pos()
	var screen := Rect2(Vector2.ZERO, s).grow(-20)
	for f in space.foes:
		var p := _on_screen(f.global_position)
		var d := f.global_position.distance_to(here)
		if p == Vector2.INF or not screen.has_point(p):
			if f.awake:
				_arrow(f.global_position, Color(red, clampf(1.3 - d / 900.0, 0.35, 1.0)), s)
			continue
		var r := clampf(f.size() * 900.0 / maxf(d, 1.0), 11.0, 90.0)
		var c := Color(red, 1.0 if f.awake else 0.45)
		_bracket(p, r, c)
		if d < 700.0:
			_str(p + Vector2(-80, r + 19), "%s  %dm" % [f.title if f.title != "" else f.cfg["label"], int(d)], 15, Color(c.lerp(UI.CREAM, 0.4), 0.95),
				HORIZONTAL_ALIGNMENT_CENTER, 160)
		if f.hp < f.max_hp:
			canvas.draw_rect(Rect2(p + Vector2(-22, -r - 9), Vector2(44, 4)), Color(0, 0, 0, 0.6))
			canvas.draw_rect(Rect2(p + Vector2(-22, -r - 9), Vector2(44.0 * clampf(f.hp / f.max_hp, 0, 1), 4)), c)
		if d < 900.0:
			var lead := _on_screen(space.lead_point(f.global_position, f.vel))
			if lead != Vector2.INF:
				canvas.draw_arc(lead, 6.0, 0, TAU, 16, Color(1.0, 0.8, 0.4, 0.95), 2.5, true)
				canvas.draw_line(p, lead, Color(1.0, 0.8, 0.4, 0.25), 1.5)
	for h in space.hulks:
		for p in h.parts:
			if not h.can_hurt(p):
				continue
			var q := _on_screen(h.part_pos(p))
			if q == Vector2.INF or not screen.has_point(q):
				continue
			var d := h.part_pos(p).distance_to(here)
			var c := red if p.kind == "turret" else (Color(0.45, 0.9, 1.0) if p.kind == "node" else UI.GOLD)
			_bracket(q, clampf(p.size * 800.0 / maxf(d, 1.0), 9.0, 80.0), Color(c, 0.9))
			if p.kind != "turret":
				_str(q + Vector2(-60, clampf(p.size * 800.0 / maxf(d, 1.0), 9.0, 80.0) + 16),
					"SHIELD NODE" if p.kind == "node" else "REACTOR", 13, c, HORIZONTAL_ALIGNMENT_CENTER, 120)
			if p.hp < p.max_hp:
				canvas.draw_rect(Rect2(q + Vector2(-22, -26), Vector2(44.0 * p.hp / p.max_hp, 4)), c)
	# Missile locks
	for o in space.locks_on:
		var p := _on_screen(space._lock_pos(o))
		if p != Vector2.INF and canvas.get_rect().grow(80.0).has_point(p):
			var r := 20.0 + space.locks_on.count(o) * 3.0
			canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 9), p + Vector2(-7, -r - 20), p + Vector2(7, -r - 20)]), Color(0.5, 0.98, 1.0))
			canvas.draw_arc(p, r, 0, TAU, 28, Color(0.5, 0.98, 1.0), 2.5, true)
	if space.lock_target is Array or space.lock_target is Dictionary or is_instance_valid(space.lock_target):
		var p := _on_screen(space._lock_pos(space.lock_target))
		if p != Vector2.INF:
			canvas.draw_arc(p, 46.0 - space.lock_t * 55.0, space.clock * 5.0, space.clock * 5.0 + TAU * space.lock_t / 0.42, 24,
				Color(0.5, 0.98, 1.0, 0.9), 3.0, true)
	# Where to go
	if space.stage.get("do", "") in ["reach", "collect", "locks", "escort", "gate", "strike"]:
		var g := space.goal.global_position
		var p := _on_screen(g)
		var d := g.distance_to(here)
		if p == Vector2.INF or not screen.has_point(p):
			_arrow(g, UI.ORANGE, s, true)
		else:
			canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -34), p + Vector2(9, -45), p + Vector2(0, -56), p + Vector2(-9, -45)]), UI.ORANGE)
			_str(p + Vector2(-50, -62), "%dm" % int(d), 15, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 100)

func _arc_gauge(c: Vector2, r: float, a: float, b: float, k: float, col: Color, w := 9.0) -> void:
	canvas.draw_arc(c, r, a, b, 40, Color(0, 0, 0, 0.45), w + 3.0, true)
	canvas.draw_arc(c, r, a, b, 40, Color(col, 0.16), w, true)
	if k > 0.005:
		canvas.draw_arc(c, r, a, lerpf(a, b, clampf(k, 0.0, 1.0)), 40, col, w, true)

func _draw_gauges(s: Vector2) -> void:
	# Two arcs cradle the ship: shield and hull on the left, boost and speed on the right
	var c := Vector2(s.x * 0.5, s.y * 0.56)
	var r := s.y * 0.27
	_arc_gauge(c, r, PI * 1.12, PI * 0.86, space.shield / space.max_shield(), Color(0.4, 0.82, 1.0))
	_arc_gauge(c, r + 15.0, PI * 1.12, PI * 0.86, space.hull / 100.0, UI.GREEN if space.hull > 35.0 else UI.RED, 6.0)
	_arc_gauge(c, r, -PI * 0.12, PI * 0.14, space.boost / 100.0, UI.ORANGE if space.boost > 12.0 else UI.RED)
	_str(c + Vector2(-r - 92, 6), "%d" % int(space.shield + space.hull), 22, UI.CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 62, UI.title_font)
	_str(c + Vector2(r + 26, 6), "%d" % int(space.speed * 3.6), 22, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, 90, UI.title_font)
	_str(c + Vector2(r + 26, 24), "KM/S", 11, UI.MUTED)
	var n := space.max_missiles()
	var half := maxf(n * 9.0 + 12.0, 46.0)
	canvas.draw_style_box(UI.box(Color(UI.NAVY, 0.6), 12), Rect2(s.x * 0.5 - half, s.y - 67, half * 2.0, 49))
	for i in n:
		var p := Vector2(s.x * 0.5 - (n - 1) * 9.0 + i * 18.0, s.y - 34)
		var on: bool = i < space.missiles
		var q := PackedVector2Array([p + Vector2(0, -11), p + Vector2(5, -3), p + Vector2(5, 9), p + Vector2(-5, 9), p + Vector2(-5, -3)])
		canvas.draw_colored_polygon(q, Color(0.5, 0.95, 1.0) if on else Color(0.3, 0.38, 0.48, 0.5))
	_str(Vector2(s.x * 0.5 - 60, s.y - 52), "MISSILES", 11, UI.MUTED, HORIZONTAL_ALIGNMENT_CENTER, 120)

func _draw_scanner(s: Vector2) -> void:
	var c := Vector2(118, s.y - 118)
	var r := 88.0
	canvas.draw_circle(c, r + 6, Color(UI.NAVY, 0.66))
	for k in [1.0, 0.66, 0.33]:
		canvas.draw_arc(c, r * k, 0, TAU, 40, Color(0.4, 0.75, 0.95, 0.22), 1.5, true)
	canvas.draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(0.4, 0.75, 0.95, 0.12), 1.0)
	canvas.draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(0.4, 0.75, 0.95, 0.12), 1.0)
	canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(5, 6), c + Vector2(-5, 6)]), UI.CREAM)
	var inv := space.ship.global_transform.affine_inverse()
	var dot := func(p: Vector3, col: Color, size: float):
		var l: Vector3 = inv * p
		var v := Vector2(l.x, l.z) / 900.0 * r
		var edge := v.length() > r
		v = v.limit_length(r)
		var up := clampf(-l.y / 900.0 * r, -22.0, 22.0)
		if absf(up) > 2.0 and not edge:
			canvas.draw_line(c + v, c + v + Vector2(0, up), Color(col, 0.5), 1.5)
		canvas.draw_circle(c + v + Vector2(0, up if not edge else 0.0), size, col)
	for h in space.hulks:
		dot.call(h.global_position, Color(1.0, 0.55, 0.3) if h.kind in ["frigate", "carrier"] else Color(0.5, 1.0, 0.7), 6.0)
	for f in space.foes:
		dot.call(f.global_position, Color(1.0, 0.4, 0.3, 1.0 if f.awake else 0.45), 3.5)
	for t in space.post:
		if not t["got"]:
			dot.call(t["at"], UI.GOLD, 2.5)
	if space.stage.get("do", "") in ["reach", "collect", "locks", "gate", "escort"]:
		dot.call(space.goal.global_position, UI.ORANGE, 4.5)

func _draw_docket(s: Vector2) -> void:
	var text: String = space.stage.get("text", "")
	if text == "":
		return
	match space.stage["do"]:
		"wave": text += "   (%d left)" % space.foes.size()
		"collect", "locks":
			var n := 0
			for t in space.things:
				if t["done"]:
					n += 1
			text += "   (%d / %d)" % [n, space.things.size()]
	var w := maxf(300.0, UI.bold_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 40.0)
	var r := Rect2(s.x - w - 28, 24, w, 66)
	canvas.draw_style_box(UI.box(UI.PANEL, 10), r)
	canvas.draw_rect(Rect2(r.end.x - 5, r.position.y + 6, 5, r.size.y - 12), UI.ORANGE)
	canvas.draw_string(UI.title_font, r.position + Vector2(18, 28), space.data["name"], HORIZONTAL_ALIGNMENT_LEFT, w - 30, 20, UI.ORANGE)
	canvas.draw_string(UI.bold_font, r.position + Vector2(18, 52), text, HORIZONTAL_ALIGNMENT_LEFT, w - 30, 19, UI.CREAM)
	if not space.post.is_empty():
		var got := space.letters_found()
		for i in space.post.size():
			var q := Vector2(r.end.x - 20 - (space.post.size() - 1 - i) * 26.0, r.end.y + 18)
			var c := UI.GOLD if i < got else Color(UI.CREAM, 0.28)
			canvas.draw_rect(Rect2(q - Vector2(9, 6), Vector2(18, 12)), c, i < got, -1.0 if i < got else 1.5)
			canvas.draw_polyline(PackedVector2Array([q + Vector2(-9, -6), q + Vector2(0, 1.5), q + Vector2(9, -6)]), UI.NAVY if i < got else c, 1.5, true)
	if space.data.has("patrol"):
		var par: Array = space.data["par"]
		var k := 0 if space.run_time <= par[0] else (1 if space.run_time <= par[1] else 2)
		_str(Vector2(0, 58), "%s   %s until %s" % [Contracts._clock(space.run_time), Contracts.RANKS[3 - k], Contracts._clock(par[k])], 30,
			Contracts.RANK_COLORS[3 - k], HORIZONTAL_ALIGNMENT_CENTER, s.x)

func _draw_boss(s: Vector2) -> void:
	var name_ := ""
	var k := 0.0
	var c := Color(1.0, 0.42, 0.3)
	for f in space.foes:
		if f.kind in ["ace", "runner"]:
			name_ = f.title
			k = f.hp / f.max_hp
	if space.freighter != null and is_instance_valid(space.freighter) and space.stage.get("do", "") == "escort":
		name_ = space.freighter.title
		k = space.freighter.hp / space.freighter.max_hp
		c = Color(0.5, 1.0, 0.7) if k > 0.35 else UI.RED
	if space.stage.get("do", "") == "strike":
		for h in space.hulks:
			if h.armed and not h.broken:
				name_ = "%s   %s" % [h.title, "SHIELD NODES: %d" % h.nodes_left() if h.nodes_left() > 0 else "REACTOR EXPOSED"]
				k = h.core().hp / h.core().max_hp
				if h.nodes_left() > 0:
					c = Color(0.45, 0.85, 1.0)
	if name_ == "":
		return
	var w := 560.0
	var x := (s.x - w) * 0.5
	var y := 96.0 if space.data.has("patrol") else 56.0
	_str(Vector2(x, y - 8), name_, 19, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, w, UI.title_font)
	canvas.draw_rect(Rect2(x, y, w, 12), Color(0, 0, 0, 0.6))
	canvas.draw_rect(Rect2(x + 2, y + 2, (w - 4) * clampf(k, 0, 1), 8), c)

func _draw_hits(s: Vector2) -> void:
	for h in _hits:
		var l: Vector3 = space.cam.global_transform.affine_inverse() * (h[0] as Vector3)
		var a := Vector2(l.x, -l.y if absf(l.y) > absf(l.z) * 0.3 else l.z).angle()
		canvas.draw_arc(s * 0.5, s.y * 0.36, a - 0.22, a + 0.22, 14, Color(1.0, 0.35, 0.25, h[1] * 0.8), 9.0, true)

func _draw_words(s: Vector2) -> void:
	if _title_t > 0.0:
		var k := clampf(minf(4.2 - _title_t, _title_t) * 2.0, 0.0, 1.0)
		_str(Vector2(0, s.y * 0.24), _title, 54, Color(UI.CREAM, k), HORIZONTAL_ALIGNMENT_CENTER, s.x, UI.title_font)
	if _alert_t > 0.0:
		_str(Vector2(0, s.y * 0.34), _alert, 34, Color(UI.ORANGE, clampf(_alert_t * 2.0, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_CENTER, s.x, UI.title_font)
	if not _report.is_empty():
		for i in _report.size():
			_str(Vector2(60, s.y * 0.4 + i * 38.0), _report[i], 27, UI.GOLD if i == _report.size() - 1 else UI.CREAM)
	if _line != "":
		var text := _line.substr(0, int(_shown))
		var w := minf(820.0, s.x - 460.0)
		var lines := UI.body_font.get_multiline_string_size(_line, HORIZONTAL_ALIGNMENT_LEFT, w - 48, 20)
		var r := Rect2((s.x - w) * 0.5, s.y - 122 - lines.y, w, lines.y + 46)
		canvas.draw_style_box(UI.box(Color(UI.NAVY, 0.84), 14), r)
		var c: Color = SPEAKERS.get(_who, UI.GOLD)
		canvas.draw_rect(Rect2(r.position + Vector2(0, 10), Vector2(5, r.size.y - 20)), c)
		canvas.draw_string(UI.title_font, r.position + Vector2(24, 27), _who.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, c)
		canvas.draw_multiline_string(UI.body_font, r.position + Vector2(24, 50), text, HORIZONTAL_ALIGNMENT_LEFT, w - 48, 20, -1, UI.CREAM)
