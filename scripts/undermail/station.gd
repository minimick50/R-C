class_name Station
extends Vault
## The halls themselves: twelve kinds of old postal machinery to get past. Each function lays one out along +Z from its door,
## and leaves `plan` behind, the places that matter in order, for the automatic player in tools/dev.

const END := 11.0                # the landing at the far end, with the door in its side wall

func _ends(r: Dictionary, first := 6.0) -> void:
	_slab(r, -W, W, 0, first)
	_slab(r, -W, W, float(r["len"]) - END, float(r["len"]), r["rise"])

func _lerp(a: float, b: float) -> float:
	return lerpf(a, b, hard)

# ------------------------------------------------------------------ parcels coming the other way down a long belt
func _hall_belts(side: int) -> void:
	var r := _begin("belts", 45.0, 0.0, side)
	var n: Node3D = r["node"]
	_ends(r)
	var z0 := 6.0
	var z1 := 34.0
	var v := _lerp(3.4, 5.2)
	var b := StaticBody3D.new()
	n.add_child(b)
	b.position = Vector3(0, 0, (z0 + z1) * 0.5)
	var long := z1 - z0
	var top := Build.box(b, Vector3(6.4, 0.5, long), _belt_skin(-v), Vector3(0, -0.25, 0))
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(b, Vector3(6.4, 0.5, long), Vector3(0, -0.25, 0))
	b.constant_linear_velocity = n.global_basis * Vector3(0, 0, -v)
	for s in [-1, 1]:
		Build.box(b, Vector3(0.4, 0.8, long), _mat["dado"], Vector3(3.4 * s, -0.2, 0))
		Build.box(b, Vector3(0.5, 0.1, long), _mat["brass"], Vector3(3.4 * s, 0.23, 0))
		Build.collider_box(b, Vector3(0.4, 0.8, long), Vector3(3.4 * s, -0.2, 0))
	for k in 5:
		var z := z0 + 2.0 + k * (long - 4.0) / 4.0
		for s in [-1, 1]:
			_post(r, 3.0 * s, z, -0.5)
	_floor_at(n, -3.2, 3.2, z0, z1, 0.0)
	# The hopper that keeps feeding it
	Build.box(n, Vector3(5.6, 2.2, 3.0), _mat["dado"], Vector3(0, 7.6, z1 - 2.4))
	Build.box(n, Vector3(5.9, 0.25, 3.3), _mat["brass"], Vector3(0, 6.5, z1 - 2.4))
	Build.box(n, Vector3(4.6, 1.2, 2.2), _mat["iron"], Vector3(0, 5.9, z1 - 2.4))
	var boxes := []
	var count := 5 if hard < 0.5 else 6
	for k in count:
		var a := AnimatableBody3D.new()
		a.sync_to_physics = false
		n.add_child(a)
		var wide := 2.3
		Models.place(a, "props/prop_crate", Vector3.ZERO, 0.0, Vector3(wide / 1.25, 1.12, 1.3),
			{"paint_body": [Color(0.78, 0.55, 0.32), Color(0.7, 0.28, 0.22), Color(0.25, 0.42, 0.55)][k % 3]})
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(wide, 1.3, 1.6)
		shape.shape = bs
		shape.position.y = 0.65
		a.add_child(shape)
		boxes.append([a, [-1.9, 1.9, 0.0, 1.9, -1.9, 0.0][k % 6], float(k) / count])
	var belt := {"room": r, "z0": z0, "z1": z1 - 2.4, "v": v, "boxes": boxes, "t": 0.0, "rest": 0.0}
	_belts.append(belt)
	r["belt"] = belt
	r["plan"] = [Vector3(0, 0, 5.0), Vector3(0, 0, z1 + 2.0)]

func _parcels(b: Dictionary, delta: float) -> void:
	var r: Dictionary = b["room"]
	if absi(int(r["index"]) - here) > 1:
		return
	b["t"] += delta
	b["rest"] -= delta
	var n: Node3D = r["node"]
	var z0: float = b["z0"]
	var z1: float = b["z1"]
	var lane := z1 - z0 + 6.0
	var p := n.to_local(player.global_position)
	for k in (b["boxes"] as Array).size():
		var x: Array = b["boxes"][k]
		var s := fposmod(float(b["t"]) * float(b["v"]) + float(x[2]) * lane, lane)
		var a: AnimatableBody3D = x[0]
		var z := z1 - s
		var y := 0.0
		if s < 1.6:
			z = z1
			y = 5.4 * (1.0 - pow(s / 1.6, 2.0))
		elif z < z0:
			y = -0.35 * pow(z0 - z, 2.0) * 1.4
		else:
			z += 1.6
		a.position = Vector3(x[1], y, minf(z, z1))
		if b["rest"] <= 0.0 and p.y < 1.05 and p.y > -0.4 and absf(p.x - float(x[1])) < 1.4 and p.z < a.position.z and p.z > a.position.z - 1.35:
			b["rest"] = 0.7
			player.take_damage(hurt(0.05), player.global_position)
			player.shove(n.global_basis * Vector3(6.0 if p.x > float(x[1]) else -6.0, 3.5, -8.0))
			Sfx.play_at("imp_body_heavy", player.global_position, -4.0)

# ------------------------------------------------------------------ postmarking hammers over a narrow walk
func _hall_hammers(side: int) -> void:
	var count := 4 if hard < 0.55 else 5
	var r := _begin("hammers", 6.0 + count * 5.2 + END + 1.0, 0.0, side)
	var n: Node3D = r["node"]
	_ends(r)
	var z1 := float(r["len"]) - END
	_slab(r, -1.9, 1.9, 6.0, z1, 0.0, 0.5)
	var hammers := []
	var period := _lerp(3.0, 2.35)
	for k in count:
		var z := 9.4 + k * 5.2
		hammers.append(PostHammer.make(n, Vector3(0, 0, z), period, k * 0.31, {"paint_red": look.get("machine", Color(0.78, 0.2, 0.16))}))
		(hammers[k] as PostHammer).damage = hurt(0.14)
		Build.cyl(n, 0.75, 3.4, _mat["dado"], Vector3(0, 11.2, z), Vector3.ZERO, -1.0, 16)
		Build.cyl(n, 0.85, 0.3, _mat["brass"], Vector3(0, 9.6, z), Vector3.ZERO, -1.0, 16)
		Build.box(n, Vector3(3.3, 0.05, 3.3), Build.mat(Color(0.95, 0.75, 0.25), 0.6), Vector3(0, 0.005, z))
		Build.box(n, Vector3(2.9, 0.06, 2.9), _mat["iron"], Vector3(0, 0.008, z))
		_post(r, 0, z, -0.45)
	r["hammers"] = hammers
	r["plan"] = [Vector3(0, 0, 6.6)]
	for k in count:
		r["plan"].append(Vector3(0, 0, 12.0 + k * 5.2))

# ------------------------------------------------------------------ parcel trays on their rounds
func _tray(r: Dictionary, pts: Array, speed: float, wait := 0.7) -> Mover:
	var n: Node3D = r["node"]
	var at := []
	for p in pts:
		at.append(n.to_global(p))
	var m := Mover.make(n, at, Vector3(3.3, 0.35, 3.3), {"speed": speed, "wait": wait})
	m.global_basis = n.global_basis
	Models.place(m, "undermail/tray", Vector3.ZERO, 0.0, 1.0, {"enamel_blue": look["dado"]})
	return m

func _hall_trays(side: int) -> void:
	var r := _begin("trays", 45.0, 0.0, side)
	var n: Node3D = r["node"]
	_ends(r)
	var v := _lerp(2.6, 4.2)
	var trays := [
		_tray(r, [Vector3(-3.6, 0, 9.7), Vector3(3.6, 0, 9.7)], v),
		_tray(r, [Vector3(0, 0, 18.4), Vector3(0, 1.4, 23.6)], v, 1.0),
		_tray(r, [Vector3(3.8, 0.8, 28.6), Vector3(-3.8, 0.8, 28.6)], v),
	]
	_slab(r, -1.7, 1.7, 12.8, 16.0, 0.0, 0.6)
	_post(r, 0, 14.4, -0.5)
	r["trays"] = trays
	r["plan"] = [Vector3(0, 0, 5.2), Vector3(0, 0, 14.4), Vector3(0, 0, 36.0)]
	if hard > 0.4:
		var j := SteamJet.make(n, Vector3(0, 0, 14.4), 0.9, 2.2, 0.0, look.get("steam", Color(0.92, 0.95, 1.0)))
		j.damage = hurt(0.07)
		r["jets"] = [j]
	for s in [-1, 1]:
		Build.box(n, Vector3(0.18, 0.18, 26.0), _mat["brass"], Vector3(6.6 * s, 0.6, 20.0))

# ------------------------------------------------------------------ a floor that has come loose
func _hall_tiles(side: int) -> void:
	var rows := 10
	var step := 2.6
	var r := _begin("tiles", 6.0 + rows * step + END + 0.2, 0.0, side)
	var n: Node3D = r["node"]
	_ends(r)
	var tiles := []
	var col := 1
	var skin := func(at: Node3D, size: float):
		Build.box(at, Vector3(size, 0.34, size), _mat["floor"], Vector3(0, -0.17, 0))
		Build.box(at, Vector3(size + 0.08, 0.1, size + 0.08), _mat["brass"], Vector3(0, -0.12, 0))
		Build.cyl(at, 0.5, 0.35, _mat["iron"], Vector3(0, -0.45, 0), Vector3.ZERO, 0.25, 8)
	var way := []
	for i in rows:
		# One sure way through, and a few that only look like it
		var keep := {col: true}
		way.append(Vector3((float(col) - 1.5) * step, 0, 6.0 + step * (i + 0.5)))
		if i > 0 and rng.randf() < 0.55:
			var to := clampi(col + (1 if rng.randf() < 0.5 else -1), 0, 3)
			keep[to] = true
			col = to
		if rng.randf() < _lerp(0.6, 0.3):
			keep[rng.randi() % 4] = true
		for c in keep:
			var t := LooseTile.make(n, Vector3((float(c) - 1.5) * step, 0, 6.0 + step * (i + 0.5)), 2.4, skin)
			tiles.append(t)
		if way[-1].x != (float(col) - 1.5) * step:
			way.append(Vector3((float(col) - 1.5) * step, 0, 6.0 + step * (i + 0.5)))
	r["tiles"] = tiles
	r["plan"] = [Vector3((1 - 1.5) * step, 0, 5.2)] + way + [Vector3(way[-1].x, 0, 6.0 + rows * step + 2.0)]

# ------------------------------------------------------------------ sorting arms, and three bells to ring behind them
func _hall_arms(side: int) -> void:
	var two := hard > 0.35
	var r := _begin("arms", 44.0 if two else 31.0, 0.0, side)
	var n: Node3D = r["node"]
	var length: float = r["len"]
	_slab(r, -W, W, 0, length)
	r["locked"] = true
	var arms := [Sweeper.make(n, Vector3(0, 0, 11.6), _lerp(1.15, 1.6), {"enamel_blue": look["dado"]})]
	if two:
		arms.append(Sweeper.make(n, Vector3(0, 0, 25.4), -_lerp(1.25, 1.75), {"enamel_blue": look["dado"]}))
	for a in arms:
		(a as Sweeper).damage = hurt(0.09)
		Build.torus(n, 6.7, 6.95, _mat["brass"], (a as Sweeper).position + Vector3(0, 0.0, 0))
	var at := [Vector3(6.9, 0, 5.6), Vector3(-6.9, 0, 17.6), Vector3(0, 0, 20.4)] if not two else [Vector3(6.9, 0, 5.6),
		Vector3(-6.9, 0, 18.4), Vector3(6.9, 0, 31.6)]
	r["left"] = 3
	r["bells"] = []
	for i in 3:
		var box := [{}]
		box[0] = _bell(r, at[i], func():
			r["left"] -= 1
			(box[0]["light"] as OmniLight3D).light_color = Color(0.3, 1.0, 0.5)
			if r["left"] <= 0:
				Game.notify.emit("The way is open", UI.CYAN)
				finish(r)
			else:
				Game.notify.emit("Bell %d of 3" % (3 - int(r["left"])), UI.GOLD), {"pitch": 0.9 + i * 0.14})
		r["bells"].append(box[0])
	r["arms"] = arms
	r["start"] = func(): Game.say("Pip", "Three counter bells. Ring for attention. I mean hit them.")
	r["plan"] = at

# ------------------------------------------------------------------ burst pipes along a walkway that turns corners
func _hall_steam(side: int) -> void:
	var r := _begin("steam", 47.0, 0.0, side)
	var n: Node3D = r["node"]
	_ends(r)
	var w := 1.45
	var pts := [Vector2(0, 6), Vector2(0, 12), Vector2(-5, 12), Vector2(-5, 20), Vector2(5, 20), Vector2(5, 28), Vector2(0, 28), Vector2(0, 36)]
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		if a.x == b.x:
			_slab(r, a.x - w, a.x + w, a.y + (w if i > 0 else 0.0), b.y + (w if i < pts.size() - 2 else 0.0), 0.0, 0.45)
		else:
			_slab(r, minf(a.x, b.x) - (w if b.x < a.x else -w), maxf(a.x, b.x) + (w if b.x > a.x else -w), a.y - w, a.y + w, 0.0, 0.45)
		_post(r, b.x, b.y - (1.0 if i == pts.size() - 2 else 0.0), -0.4)
	var jets := []
	var spots := [Vector3(0, 0, 9.2), Vector3(-2.6, 0, 12), Vector3(-5, 0, 16.2), Vector3(0, 0, 20), Vector3(5, 0, 24.2),
		Vector3(2.5, 0, 28), Vector3(0, 0, 32.4)]
	for i in spots.size():
		var j := SteamJet.make(n, spots[i], _lerp(1.0, 1.3), _lerp(1.9, 1.45), i * 0.37, look.get("steam", Color(0.92, 0.95, 1.0)))
		j.damage = hurt(0.09)
		jets.append(j)
	r["jets"] = jets
	r["plan"] = [Vector3(0, 0, 7.0), Vector3(0, 0, 11.4), Vector3(-4.4, 0, 12), Vector3(-5, 0, 13.6), Vector3(-5, 0, 18.8),
		Vector3(-3.4, 0, 20), Vector3(3.4, 0, 20), Vector3(5, 0, 21.8), Vector3(5, 0, 26.6), Vector3(4.2, 0, 28), Vector3(0.4, 0, 28.4),
		Vector3(0, 0, 30.4), Vector3(0, 0, 37.5)]

# ------------------------------------------------------------------ up a shaft, ledge by ledge
func _hall_climb(side: int) -> void:
	var r := _begin("climb", 37.0, 9.0, side)
	var n: Node3D = r["node"]
	_ends(r)
	for l in [[-4.4, 9.4, 1.6], [0.2, 12.0, 3.2], [1.0, 18.2, 6.6], [-4.4, 21.4, 7.9]]:
		_slab(r, l[0] - 2.0, l[0] + 2.0, l[1] - 1.7, l[1] + 1.7, l[2], 0.6)
		_post(r, l[0], l[1], l[2] - 0.5)
	r["trays"] = [_tray(r, [Vector3(5.2, 3.2, 14.6), Vector3(5.2, 6.6, 14.6)], _lerp(2.0, 3.0), 1.2)]
	r["plan"] = [Vector3(-1.5, 0, 5.2), Vector3(-4.4, 1.6, 9.4), Vector3(0.2, 3.2, 12.0), Vector3(1.0, 6.6, 18.2), Vector3(-4.4, 7.9, 21.4),
		Vector3(-2.0, 9.0, 28.0)]
	if look.get("light_feet", false):
		FloatField.make(n, n.to_global(Vector3(0, 0, 15.0)), 7.4, 17.0)

# ------------------------------------------------------------------ a sorting hall with squatters in it
func _hall_fight(side: int) -> void:
	var r := _begin("fight", 36.0, 0.0, side)
	var n: Node3D = r["node"]
	_slab(r, -W, W, 0, 36.0)
	r["locked"] = true
	for c in [[-4.6, 12.0, 20.0], [4.8, 15.0, 70.0], [-1.0, 20.0, 45.0], [5.0, 24.0, 10.0], [-5.2, 25.0, 80.0]]:
		Structures.stand(n, "props/prop_container", Vector3(c[0], 0, c[1]), Vector3(2.0, 1.9, 2.0), Vector3(0.8, 0.85, 0.42),
			{"paint_body": look["dado"]}, c[2])
	var siege := Siege.new()
	n.add_child(siege)
	siege.position = Vector3(0, 0, 17.0)
	siege.reach = 40.0
	siege.spread = 1.2
	var few: Array = foes
	siege.waves = [[few[0], few[0], few[1]], [few[1], few[0], few[1], few[0]], [few[2], few[1], few[0]] if hard < 0.6 else [few[2], few[2], few[1], few[0]]]
	siege.gates = [n.to_global(Vector3(-5.0, 0, 30.0)), n.to_global(Vector3(4.8, 0, 28.0)), n.to_global(Vector3(0, 0, 25.0))]
	siege.won.connect(func():
		Game.notify.emit("The hall is clear", UI.CYAN)
		finish(r))
	siege.lost.connect(func(): r["seen"] = false)
	r["siege"] = siege
	r["start"] = func():
		Sfx.play("alarm", -8.0)
		Game.say("Pip", ["Squatters. Second-class ones.", "They have been opening the post. All of it.", "Company. Lots of company."].pick_random())
		siege.start()
	r["plan"] = [Vector3(0, 0, 9.0)]

# ------------------------------------------------------------------ the letter line: a rail to ride over the drop
func _hall_rail(side: int) -> void:
	var r := _begin("rail", 72.0, 0.0, side)
	var n: Node3D = r["node"]
	_ends(r)
	var pts := []
	for p in [Vector3(0, 0.75, 4.6), Vector3(0, 0.9, 9.0), Vector3(-4.2, 0.2, 18.0), Vector3(-3.4, 2.2, 27.0), Vector3(3.6, 3.4, 36.0),
			Vector3(4.0, 0.6, 45.0), Vector3(0, 0.3, 53.0), Vector3(0, 1.0, 60.6)]:
		pts.append(n.to_global(p))
	var g := GrindRail.make(n, pts, {"free": true, "speed": _lerp(14.0, 18.0), "color": Color(1.0, 0.72, 0.3), "landing": n.to_global(Vector3(0, 0.1, 64.5))})
	for f in ([0.36, 0.66] if hard < 0.6 else [0.28, 0.5, 0.74]):
		g.add_block(g.length * f)
	r["rail"] = g
	r["start"] = func(): Game.say("Pip", "The letter line. You are first class today. Jump on.")
	r["plan"] = [Vector3(0, 0, 4.2), Vector3(0, 0, 64.0)]

# ------------------------------------------------------------------ the paternoster: a great wheel of trays
func _hall_wheel(side: int) -> void:
	var twice := hard > 0.6
	var rad := 5.4
	var lift := 4.4
	var r := _begin("wheel", (33.6 if not twice else 52.0), lift * (2.0 if twice else 1.0), side)
	var n: Node3D = r["node"]
	var length: float = r["len"]
	_slab(r, -W, W, 0, 6.0)
	_slab(r, -W, W, length - END, length, r["rise"])
	r["wheels"] = []
	for w in (2 if twice else 1):
		var c := Vector3(0, lift * w, 6.0 + 1.9 + rad + 0.35 + w * 18.4)
		if w == 0 and twice:
			_slab(r, -3.0, 3.0, c.z + rad + 0.1, c.z + 18.4 - rad - 2.2, lift, 0.7)
			_post(r, 0, c.z + rad + 2.0, lift - 0.5)
		var turn := Node3D.new()
		n.add_child(turn)
		turn.position = c
		for s in [-1, 1]:
			Build.torus(turn, rad - 0.14, rad + 0.14, _mat["brass"], Vector3(2.3 * s, 0, 0), Vector3(0, 0, 90))
			for k in 3:
				Build.box(turn, Vector3(0.14, rad * 2.0, 0.22), _mat["dado"], Vector3(2.3 * s, 0, 0), Vector3(k * 60.0, 0, 0))
			Build.cyl(turn, 0.7, 0.4, _mat["brass"], Vector3(2.3 * s, 0, 0), Vector3(0, 0, 90), -1.0, 18)
		Build.cyl(n, 0.3, W * 2.0, _mat["iron"], c, Vector3(0, 0, 90), -1.0, 12)
		var trays := []
		for k in 6:
			var a := AnimatableBody3D.new()
			a.sync_to_physics = false
			n.add_child(a)
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(3.3, 0.35, 3.3)
			cs.shape = bs
			cs.position.y = -0.175
			a.add_child(cs)
			Models.place(a, "undermail/tray", Vector3.ZERO, 0.0, 1.0, {"enamel_blue": look["dado"]})
			Build.box(a, Vector3(4.6, 0.12, 0.12), _mat["iron"], Vector3(0, -0.1, 0))
			trays.append(a)
		r["wheels"].append({"c": c, "rad": rad, "turn": turn, "trays": trays, "rate": _lerp(0.32, 0.45), "a": 0.0})
	r["plan"] = [Vector3(0, 0, 5.2), Vector3(0, r["rise"], length - END + 2.0)]

func _wheels(delta: float) -> void:
	for r in rooms:
		if not r.has("wheels") or absi(int(r["index"]) - here) > 1:
			continue
		for w in r["wheels"]:
			w["a"] = wrapf(float(w["a"]) + float(w["rate"]) * delta, 0.0, TAU)
			(w["turn"] as Node3D).rotation.x = w["a"]
			for k in 6:
				# The near side goes up, the top goes forward
				var a: float = float(w["a"]) + k * TAU / 6.0
				(w["trays"][k] as AnimatableBody3D).position = (w["c"] as Vector3) + Vector3(0, sin(a), -cos(a)) * float(w["rad"])

func _physics_process(delta: float) -> void:
	_wheels(delta)
	super._physics_process(delta)

# ------------------------------------------------------------------ ring them in the order they ring themselves
func _hall_chimes(side: int) -> void:
	var r := _begin("chimes", 34.0, 0.0, side)
	var n: Node3D = r["node"]
	_slab(r, -W, W, 0, 34.0)
	r["locked"] = true
	var tones := [Color(1.0, 0.4, 0.3), Color(0.35, 0.75, 1.0), Color(1.0, 0.82, 0.3), Color(0.5, 1.0, 0.5)]
	var pitch := [0.72, 0.9, 1.08, 1.36]
	r["bells"] = []
	for i in 4:
		var a := deg_to_rad(-54.0 + i * 36.0)
		var at := Vector3(sin(a) * 7.0, 0, 13.0 + cos(a) * 6.0)
		var b := _bell(r, at, func(): _chime_hit(r, i), {"once": false, "pitch": pitch[i], "color": tones[i]})
		Build.torus(n, 1.05, 1.25, Build.glow(tones[i], 1.4), at + Vector3(0, 0.02, 0))
		(b["light"] as OmniLight3D).light_energy = 0.5
		r["bells"].append(b)
	var rounds := [3, 4] if hard < 0.5 else [4, 5]
	r["rounds"] = []
	for q in rounds:
		var s := []
		for k in q:
			var pick := rng.randi() % 4
			while k > 0 and pick == s[-1]:
				pick = rng.randi() % 4
			s.append(pick)
		r["rounds"].append(s)
	r["round"] = 0
	r["heard"] = 0
	r["showing"] = false
	r["tones"] = tones
	r["pitch"] = pitch
	r["start"] = func():
		Game.say("Pip", "It is ringing its own bells. I think it wants them rung back. In order.")
		_chime_show(r)
	r["plan"] = [Vector3(0, 0, 9.0)]
	# A plate to stand on to hear it again
	Build.cyl(n, 1.3, 0.12, _mat["brass"], Vector3(0, 0.06, 8.0), Vector3.ZERO, -1.0, 28)
	Build.cyl(n, 1.05, 0.14, Build.mat(look["dado"], 0.4), Vector3(0, 0.07, 8.0), Vector3.ZERO, -1.0, 28)
	Interactable.create(n, Vector3(0, 1.0, 8.0), "Hear the bells again", func(): _chime_show(r), 1.8, func(): return not r["done"] and not r["showing"])

func _chime_flash(r: Dictionary, i: int) -> void:
	var b: Dictionary = r["bells"][i]
	var l: OmniLight3D = b["light"]
	Sfx.play_at("crystal_ring", l.global_position, 3.0, r["pitch"][i])
	FX.ring((b["node"] as Node3D).global_position + Vector3.UP * 1.2, r["tones"][i], 3.4, 0.45)
	FX.flash(l.global_position - Vector3.UP * 0.5, r["tones"][i], 1.3, 0.3)
	l.light_energy = 4.5
	l.create_tween().tween_property(l, "light_energy", 0.5, 0.5)

func _chime_show(r: Dictionary) -> void:
	if r["showing"] or r["done"]:
		return
	r["showing"] = true
	r["heard"] = 0
	await get_tree().create_timer(1.0).timeout
	for i in r["rounds"][r["round"]]:
		if not is_inside_tree():
			return
		_chime_flash(r, i)
		await get_tree().create_timer(_lerp(0.75, 0.55)).timeout
	r["showing"] = false

func _chime_hit(r: Dictionary, i: int) -> void:
	if r["showing"] or r["done"]:
		return
	var want: Array = r["rounds"][r["round"]]
	if want[r["heard"]] != i:
		Sfx.play("wpn_dry", 2.0, 0.6)
		Game.notify.emit("Not that one. Listen again.", UI.RED)
		_chime_show(r)
		return
	r["heard"] += 1
	var l: OmniLight3D = r["bells"][i]["light"]
	l.light_energy = 3.5
	l.create_tween().tween_property(l, "light_energy", 0.5, 0.5)
	if r["heard"] < want.size():
		return
	r["round"] += 1
	if r["round"] >= (r["rounds"] as Array).size():
		Game.notify.emit("The way is open", UI.CYAN)
		finish(r)
	else:
		Game.notify.emit("Correct. One more, and it is a longer one.", UI.CYAN)
		_chime_show(r)

# ------------------------------------------------------------------ hammers coming down on a belt that will not wait
func _hall_press(side: int) -> void:
	var r := _begin("press", 44.0, 0.0, side)
	var n: Node3D = r["node"]
	_ends(r)
	var z0 := 6.0
	var z1 := 33.0
	var v := _lerp(2.4, 3.4)
	var long := z1 - z0
	var b := StaticBody3D.new()
	n.add_child(b)
	b.position = Vector3(0, 0, (z0 + z1) * 0.5)
	Build.box(b, Vector3(4.4, 0.5, long), _belt_skin(v), Vector3(0, -0.25, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.collider_box(b, Vector3(4.4, 0.5, long), Vector3(0, -0.25, 0))
	b.constant_linear_velocity = n.global_basis * Vector3(0, 0, v)
	for s in [-1, 1]:
		Build.box(b, Vector3(0.36, 0.8, long), _mat["dado"], Vector3(2.4 * s, -0.2, 0))
		Build.box(b, Vector3(0.46, 0.1, long), _mat["brass"], Vector3(2.4 * s, 0.23, 0))
		Build.collider_box(b, Vector3(0.36, 0.8, long), Vector3(2.4 * s, -0.2, 0))
	_floor_at(n, -2.2, 2.2, z0, z1, 0.0)
	var hammers := []
	for k in 4:
		var h := PostHammer.make(n, Vector3(0, 0, 11.0 + k * 6.0), _lerp(2.7, 2.2), k * 0.42, {"paint_red": look.get("machine", Color(0.78, 0.2, 0.16))})
		h.damage = hurt(0.14)
		hammers.append(h)
		Build.cyl(n, 0.75, 3.4, _mat["dado"], Vector3(0, 11.2, 11.0 + k * 6.0), Vector3.ZERO, -1.0, 16)
		_post(r, 0, 11.0 + k * 6.0, -0.45)
	r["hammers"] = hammers
	r["plan"] = [Vector3(0, 0, 5.0), Vector3(0, 0, 8.4), Vector3(0, 0, 14.0), Vector3(0, 0, 20.0), Vector3(0, 0, 26.0), Vector3(0, 0, 36.0)]
