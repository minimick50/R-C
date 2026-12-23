class_name TallOrder
extends Pastime
## A Tall Order, across the empty field on Farthing. Carry parcels from the counter to Mrs Abernathy's door, stacked in his arms.
## The stack leans when he starts, stops, turns or lands, and the top ones go first. Every trip there are two more of them.

const A := Vector2(-12, 13)
const B := Vector2(31, 15)
const LIMIT := 80.0
const WANT := 40
const FIRST := 6

var left := 0.0
var got := 0
var load_ := 0
var trip := 0
var lean := Vector2.ZERO
var _sway := Vector2.ZERO
var _was := Vector3.ZERO
var _air := false
var _slip := 0.0
var dropped := 0
var _pile: Array[Node3D] = []
var _stack: Node3D
var _boxes: Array[Node3D] = []
var _tall: Array[float] = []
var _arrow: Node3D

static func add_to(scene: Node3D) -> void:
	var t := TallOrder.new()
	t.name = "TallOrder"
	t.w = scene
	scene.add_child(t)

## The field, from the counter to the door, which trees and rocks leave alone.
static func on(p: Vector2, margin := 0.0) -> bool:
	return p.x > A.x - 6.0 - margin and p.x < B.x + 8.0 + margin and absf(p.y - 14.0) < 8.5 + margin

func _at(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, Postlands.height_at(x, z) + lift, z)

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	_counter()
	_cottage(rng)
	# A way worn across the field, and hedges with a gap in each, never opposite one another
	var stone := Build.mat(Color(0.78, 0.7, 0.6), 0.9, 0.0, 0.0, "stone")
	var way := [Vector2(A.x + 2.6, A.y), Vector2(-1.5, 10.6), Vector2(8.5, 17.6), Vector2(18.5, 10.6), Vector2(B.x - 3.0, B.y)]
	for k in way.size() - 1:
		var n := int(way[k].distance_to(way[k + 1]) / 1.25)
		for j in n:
			var q: Vector2 = way[k].lerp(way[k + 1], (j + rng.randf_range(0.2, 0.8)) / n) + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))
			var d := Build.cyl(self, rng.randf_range(0.42, 0.62), 0.1, stone, _at(q.x, q.y, -0.01), Vector3(0, rng.randf() * 360.0, 0), -1.0, 7)
			d.scale.z = rng.randf_range(0.7, 1.0)
	for g in [[-1.5, 10.6], [8.5, 17.6], [18.5, 10.6]]:
		_hedge(g[0], g[1], rng)
	StarFloor.keep_clear(self, Vector2(9.5, 14), 5.0)
	_arrow = Build.pivot(self)
	Build.cyl(_arrow, 0.5, 0.9, Build.glow(Color(1.0, 0.8, 0.3), 2.6), Vector3.ZERO, Vector3(180, 0, 0), 0.0, 4)
	_arrow.visible = false
	_show_pile(0)

func _hedge(x: float, gap: float, rng: RandomNumberGenerator) -> void:
	var leaf := Build.mat(Color(0.42, 0.44, 0.2), 0.95, 0.0, 0.0, "leaf")
	var turn := Build.mat(Color(0.78, 0.42, 0.2), 0.95, 0.0, 0.0, "leaf")
	var post := Structures.m_wood_dark()
	for z in [gap - 1.7, gap + 1.7]:
		Build.cyl(self, 0.12, 1.7, post, _at(x, z, 0.75), Vector3.ZERO, 0.1, 8)
		Build.sphere(self, 0.17, Build.mat(Color(0.95, 0.72, 0.34), 0.3, 0.8), _at(x, z, 1.66), Vector3.ONE, 12)
	var z := 6.4
	while z < 21.8:
		if absf(z - gap) > 2.2:
			var b := StaticBody3D.new()
			add_child(b)
			b.position = _at(x, z)
			Build.collider_box(b, Vector3(0.9, 1.6, 1.0), Vector3(0, 0.3, 0))
			Build.box(b, Vector3(0.84, 1.1, 1.04), leaf, Vector3(rng.randf_range(-0.04, 0.04), 0.5, 0), Vector3(0, rng.randf_range(-3, 3), 0))
			for k in 3:
				Build.sphere(b, rng.randf_range(0.3, 0.44), turn if rng.randf() < 0.3 else leaf, Vector3(rng.randf_range(-0.2, 0.2), 1.0 + rng.randf_range(-0.06, 0.08), (k - 1) * 0.34), Vector3(1.1, 0.62, 1.0), 8)
		z += 1.0

func _counter() -> void:
	var at := _at(A.x - 3.6, A.y)
	var b := StaticBody3D.new()
	b.add_to_group("house")
	add_child(b)
	b.position = at
	b.rotation_degrees.y = 90.0
	var size := Vector3(5.4, 3.0, 3.4)
	Build.box(b, Vector3(6.0, 0.5, 4.0), Build.mat(Color(0.62, 0.56, 0.5), 0.9, 0.0, 0.0, "stone"), Vector3(0, -0.02, 0))
	Build.box(b, size, Build.mat(Color(0.93, 0.86, 0.74), 0.9, 0.0, 0.0, "plaster"), Vector3(0, 0.2 + size.y * 0.5, 0))
	Build.collider_box(b, Vector3(size.x, 3.8, size.z), Vector3(0, 1.9, 0))
	Cottage.dress(b, size, Color(0.3, 0.42, 0.56), 0.2, {"roof": "slate", "flowers": false})
	var wood := Build.mat(Color(0.5, 0.34, 0.22), 0.8, 0.0, 0.0, "planks")
	Build.box(b, Vector3(4.2, 0.14, 0.8), wood, Vector3(0, 1.15, size.z * 0.5 + 0.35))
	Build.box(b, Vector3(4.0, 1.1, 0.5), wood, Vector3(0, 0.6, size.z * 0.5 + 0.25))
	Build.collider_box(b, Vector3(4.2, 1.2, 0.8), Vector3(0, 0.6, size.z * 0.5 + 0.35))
	Build.box(b, Vector3(3.4, 1.0, 0.06), Build.glow(Color(1.0, 0.82, 0.5), 1.0), Vector3(0, 1.9, size.z * 0.5 + 0.01))
	Cottage.board(b, "TALL ORDERS", Vector3(0, 2.95, size.z * 0.5 + 0.24), Color(0.12, 0.3, 0.44), "metal", Color(1.0, 0.9, 0.66), 5.2)
	Structures.stand(self, "dress/mail_heap", _at(A.x - 3.4, A.y + 4.6), Vector3(1.8, 1.0, 1.8), 1.0) if ResourceLoader.exists("res://assets/models/dress/mail_heap.glb") else null
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 9:
		_parcel(self, rng, k).position = _at(A.x - 1.6 + (k % 3) * 0.62, A.y - 3.6 - 0.2 * (k % 2), 0.2 + (k / 3) * 0.42)
	Build.collider_box(_solid(_at(A.x - 1.0, A.y - 3.7)), Vector3(2.0, 1.3, 0.9), Vector3(0, 0.6, 0))
	NPC.create(self, "dobbs", "Dobbs", "Counter clerk, ground floor", _at(A.x - 1.0, A.y + 2.9), 100.0, {"skin": Color(0.88, 0.7, 0.58), "hair": Color(0.4, 0.28, 0.2), "hair_style": "short", "hat": "cap", "outfit": "vest", "top": Color(0.93, 0.9, 0.82), "top2": Color(0.16, 0.34, 0.48), "accent": Color(0.95, 0.72, 0.34), "pants": Color(0.24, 0.26, 0.32), "build": "slim"}, _talk)

func _solid(p: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	add_child(b)
	b.position = p
	return b

func _cottage(rng: RandomNumberGenerator) -> void:
	var b := StaticBody3D.new()
	b.add_to_group("house")
	add_child(b)
	b.position = _at(B.x + 4.4, B.y)
	b.rotation_degrees.y = -90.0
	var size := Vector3(6.2, 3.2, 4.6)
	Build.box(b, Vector3(6.8, 0.5, 5.2), Build.mat(Color(0.62, 0.56, 0.5), 0.9, 0.0, 0.0, "stone"), Vector3(0, -0.02, 0))
	Build.box(b, size, Build.mat(Color(0.86, 0.56, 0.46), 0.9, 0.0, 0.0, "brick"), Vector3(0, 0.2 + size.y * 0.5, 0))
	Build.collider_box(b, Vector3(size.x, 4.2, size.z), Vector3(0, 2.1, 0))
	Cottage.dress(b, size, Color(0.72, 0.4, 0.28), 0.2, {"roof": "tiles"})
	Build.box(b, Vector3(1.3, 2.3, 0.12), Build.mat(Color(0.2, 0.46, 0.42), 0.6, 0.0, 0.0, "planks"), Vector3(0, 1.35, size.z * 0.5 + 0.05))
	Build.sphere(b, 0.08, Build.mat(Color(0.95, 0.72, 0.34), 0.3, 0.8), Vector3(0.45, 1.3, size.z * 0.5 + 0.15), Vector3.ONE, 10)
	NPC.create(self, "abernathy", "Mrs Abernathy", "Ordered a hat", _at(B.x + 0.4, B.y + 2.6), -110.0, {"skin": Color(0.8, 0.6, 0.48), "hair": Color(0.86, 0.86, 0.9), "hair_style": "bun", "outfit": "robe", "top": Color(0.56, 0.34, 0.5), "top2": Color(0.95, 0.86, 0.72), "accent": Color(0.95, 0.86, 0.72), "pants": Color(0.36, 0.28, 0.34)}, func():
		var b_ := int(best("tall"))
		w._talk([["Mrs Abernathy", "I ordered a hat. ONE hat." if b_ == 0 else ["That's %d parcels. I can't find the stairs." % b_, "No hat yet. Forty-one spoons. No hat.", "Put them anywhere, dear. No, there isn't anywhere."][randi() % 3]]]))
	# Her pile: it fills up as he brings them
	for k in 48:
		var tier := k / 12
		var q := _parcel(self, rng, k)
		q.position = _at(B.x + 0.7 + (k % 3) * 0.6, B.y - 4.4 + ((k / 3) % 4) * 0.62 - 1.6, 0.22 + tier * 0.42)
		q.rotation.y = rng.randf_range(-0.16, 0.16)
		_pile.append(q)

func _parcel(parent: Node3D, rng: RandomNumberGenerator, k: int) -> Node3D:
	var n := Build.pivot(parent)
	var tint: Color = [Color(0.76, 0.58, 0.4), Color(0.84, 0.68, 0.48), Color(0.68, 0.5, 0.36), Color(0.86, 0.42, 0.34), Color(0.36, 0.56, 0.66)][k % 5]
	var s := Vector3(rng.randf_range(0.46, 0.62), rng.randf_range(0.34, 0.42), rng.randf_range(0.42, 0.56))
	n.set_meta("tall", s.y)
	Build.box(n, s, Build.mat(tint, 0.9, 0.0, 0.0, "canvas"), Vector3.ZERO)
	var tape := Build.mat(Color(0.96, 0.9, 0.76) if k % 2 else Color(0.8, 0.24, 0.24), 0.7)
	Build.box(n, Vector3(s.x + 0.012, s.y + 0.012, 0.07), tape, Vector3.ZERO)
	Build.box(n, Vector3(0.07, s.y + 0.012, s.z + 0.012), tape, Vector3.ZERO)
	return n

func _show_pile(n: int) -> void:
	for k in _pile.size():
		_pile[k].visible = k < n

func _talk() -> void:
	if busy:
		return
	var b := int(best("tall"))
	var lines := [["Dobbs", ["She's still waiting on that hat.", "Mind the hedges. The hedges don't mind you.", "It's not heavy. It's just TALL."][randi() % 3]]]
	if b == 0:
		lines = [["Dobbs", "All this is for Mrs Abernathy, over the field. She's been waiting eleven years, so I'd quite like it there in eighty seconds."], ["Dobbs", "I'll stack them in your arms. Six to start. Then eight. Then ten. I'm not going to stop unless you do."], ["Dobbs", "Go smoothly! Every time you start, stop or swerve, they lean. And no jumping the hedges. Well. You CAN."]]
	lines.append(w._choice([["Stack me up.", start], ["That's a lot of parcels.", func(): pass]]))
	w._talk(lines)

func start() -> void:
	if foes_near(_at(9.0, 14.0), 26.0):
		Game.notify.emit("Not with company about. Clear them off first.", UI.ORANGE)
		return
	busy = true
	left = LIMIT
	got = 0
	dropped = 0
	trip = 0
	load_ = 0
	_show_pile(0)
	hud("Go smoothly. Starting, stopping, turning and landing all make them lean")
	_arrow.visible = true
	_load_up()

func stop(why := "") -> void:
	busy = false
	hud_off()
	_arrow.visible = false
	_clear()
	if won("tall"):
		_show_pile(mini(int(best("tall")), _pile.size()))
	if why != "":
		Game.notify.emit(why, UI.CREAM)

func _clear() -> void:
	load_ = 0
	_boxes.clear()
	_tall.clear()
	if _stack:
		_stack.queue_free()
		_stack = null

func _load_up() -> void:
	_clear()
	load_ = FIRST + trip * 2
	trip += 1
	lean = Vector2.ZERO
	_sway = Vector2.ZERO
	_was = him().velocity
	_slip = 0.6
	_stack = Build.pivot(self)
	var rng := RandomNumberGenerator.new()
	rng.seed = trip * 7
	var y := 0.0
	for k in load_:
		var q := _parcel(_stack, rng, k)
		_boxes.append(q)
		_tall.append(y + float(q.get_meta("tall")) * 0.5)
		y += float(q.get_meta("tall")) + 0.01
	Sfx.play_at("ui", him().global_position, 2.0, 0.8)
	say("%d for Mrs Abernathy!" % load_, UI.GOLD, 1.3)

func _limit() -> float:
	return maxf(0.5 - 0.014 * load_, 0.24)

func _physics_process(delta: float) -> void:
	if not busy:
		return
	var p := him().global_position
	if him().dead or p.distance_to(_at(9.5, 14.0)) > 50.0:
		stop("Dobbs has put the rest away.")
		return
	left -= delta
	if left <= 0.0:
		_finish()
		return
	var here := Vector2(p.x, p.z)
	if load_ == 0:
		if here.distance_to(A) < 2.8:
			_load_up()
	else:
		# The stack is a spring that is taller, slower and sillier the more there are of them
		var v := him().velocity
		var dv := Vector2(v.x - _was.x, v.z - _was.z)
		_was = v
		var floor_ := him().is_on_floor()
		if floor_ and _air:
			_sway += Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * 0.55
		_air = not floor_
		_sway -= dv * 0.15
		_sway -= lean * (21.0 / (1.0 + 0.22 * load_)) * delta
		_sway *= exp(-1.1 * delta)
		lean += _sway * delta
		_slip -= delta
		if lean.length() > _limit() and _slip <= 0.0:
			_topple()
		if load_ == 0:
			say("All of them! Back to the counter!", UI.RED, 1.4)
		elif here.distance_to(B) < 2.8:
			_deliver()
	var goal := A if load_ == 0 else B
	_arrow.global_position = _at(goal.x, goal.y, 3.4 + sin(left * 4.0) * 0.2)
	_arrow.rotation.y += delta * 2.0

func _process(delta: float) -> void:
	if not busy or get_tree().paused:
		return
	_fade_words(delta)
	clock("%d     %d / %d" % [int(ceil(maxf(left, 0.0))), got, WANT], UI.RED if left < 10.0 else (UI.GOLD if got >= WANT else UI.CREAM))
	if _stack == null:
		return
	var f: float = him().model.global_rotation.y
	_stack.global_position = him().global_position + Vector3(sin(f) * 0.62, 1.02, cos(f) * 0.62)
	_stack.rotation.y = f
	var turn := lean.rotated(f)
	var high: float = maxf(_tall[-1], 1.0) if not _tall.is_empty() else 1.0
	for k in _boxes.size():
		var h := _tall[k]
		var u := h / high
		_boxes[k].position = Vector3(turn.x * h * (0.25 + 0.75 * u), h - lean.length_squared() * h * 0.3, turn.y * h * (0.25 + 0.75 * u))
		_boxes[k].rotation = Vector3(turn.y * u, 0, -turn.x * u)

func _topple() -> void:
	var q: Node3D = _boxes.pop_back()
	_tall.pop_back()
	load_ -= 1
	var at := q.global_position
	q.reparent(self)
	var way := Vector3(lean.x, 0, lean.y).normalized() * 1.6
	var ground := at + way * 1.4
	ground.y = Postlands.height_at(ground.x, ground.z) + 0.2
	var t := q.create_tween()
	t.tween_property(q, "global_position", (at + ground) * 0.5 + Vector3.UP * maxf(at.y - ground.y, 0.6) * 0.3, 0.22)
	t.tween_property(q, "global_position", ground, 0.25).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(q, "rotation", q.rotation + Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3)), 0.25)
	t.tween_callback(func():
		FX.dust(ground, 6, 0.6, Color(0.9, 0.82, 0.6, 0.6), 1.8)
		Sfx.play_at("hit", ground, -6.0, 0.8))
	t.tween_interval(1.6)
	t.tween_property(q, "scale", Vector3.ONE * 0.01, 0.2)
	t.tween_callback(q.queue_free)
	dropped += 1
	lean *= 0.6
	_sway *= 0.4
	_slip = 0.35
	say("Steady!", UI.ORANGE, 0.7)

func _deliver() -> void:
	got += load_
	say("%d safe!  Back for more!" % load_, UI.GREEN, 1.4)
	Sfx.play_at("crystal", him().global_position, 2.0, 0.9 + 0.08 * trip)
	FX.sparks(_at(B.x, B.y, 1.4), Color(1.0, 0.85, 0.5), 14, 4.0)
	_show_pile(mini(got, _pile.size()))
	_clear()

func _finish() -> void:
	var record := keep("tall", got)
	var pay := got * 4
	var first := false
	if got >= WANT:
		first = prize("tall", 340, 40 + pay)
		pay = 340 if first else 40 + pay
	else:
		Game.add_credits(pay)
	stop("%d parcels delivered.%s  +%d credits" % [got, "  Your best yet!" if record and got > 1 else "", pay])
	if first:
		w._talk([["Dobbs", "%d! In eighty seconds! We've never cleared a backlog before. I don't know what to do with my hands." % got], ["Pip", "Was the hat in there?"], ["Dobbs", "...The hat's still here. It was holding the door open."]])
