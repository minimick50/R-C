class_name SpaceFx
extends Node3D
## Everything in a space fight that is light, fire, dust or scrap: gunfire, explosions, exhaust ribbons, the gravel and cloud the
## ship flies through, and the credits that come tumbling out of whatever has been shot. All of it is drawn in a handful of batches.

const MAX_PUFFS := 560
const MAX_SHARDS := 80
const MAX_COINS := 40
const TRAIL := 20                  # points in an exhaust ribbon
const STEP := 0.032                # seconds between them

var space: SpaceFlight
var _puffs: Array = []             # [pos, vel, age, life, size, colour, kind, odd, turn]
var _shards: Array = []            # [pos, vel, axis, age, life, size]
var _coins: Array = []             # [node, vel, age, worth]
var _spare: Array[Node3D] = []
var _shot_mm: MultiMesh
var _puff_mm: MultiMesh
var _shard_mm: MultiMesh
var _drifting: Array[ShaderMaterial] = []
var _streaks: ShaderMaterial
var _ribbon: ImmediateMesh
var _ribbon_t := 0.0
var _light: OmniLight3D
var _wings: Array = [PackedVector3Array(), PackedVector3Array()]

static func make(p_space: SpaceFlight, noise: Texture2D, sun: Vector3) -> SpaceFx:
	var f := SpaceFx.new()
	f.space = p_space
	p_space.add_child(f)
	f._build(noise, sun)
	return f

func _pool(count: int, mesh: Mesh, mat: Material, custom := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -30000.0, Vector3.ONE * 60000.0)
	add_child(mi)
	return mm

## A batch that fills a box of space round the camera for ever: the shader does the moving.
func _filling(count: int, reach: float, mesh: Mesh, shader: Shader, sizes: Callable) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("reach", reach)
	var mm := _pool(count, mesh, m)
	mm.visible_instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = count
	for i in count:
		var b := Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU).scaled(Vector3.ONE * float(sizes.call(rng)))
		mm.set_instance_transform(i, Transform3D(b, Vector3(rng.randf_range(-reach, reach), rng.randf_range(-reach, reach), rng.randf_range(-reach, reach))))
		mm.set_instance_color(i, Color.WHITE)
	_drifting.append(m)
	return m

func _build(noise: Texture2D, sun: Vector3) -> void:
	var bolt := CapsuleMesh.new()
	bolt.radius = 0.2
	bolt.height = 9.0
	bolt.radial_segments = 6
	bolt.rings = 2
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.vertex_color_use_as_albedo = true
	bm.disable_fog = true
	_shot_mm = _pool(SpaceFlight.MAX_SHOTS, bolt, bm)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://shaders/puff.gdshader")
	pm.set_shader_parameter("noise", noise)
	_puff_mm = _pool(MAX_PUFFS, q, pm, true)
	_shard_mm = _pool(MAX_SHARDS, _splinter(5), Build.mat(Color(0.3, 0.29, 0.31), 0.6, 0.5))
	var s: Array = space.data["sky"]
	var stone: Color = space.stone()
	var grit := _filling([160, 300, 460][Game.quality], 150.0, _splinter(9), preload("res://shaders/drift.gdshader"),
		func(r: RandomNumberGenerator): return lerpf(0.16, 1.15, pow(r.randf(), 2.4)))
	grit.set_shader_parameter("tint", stone)
	var streak := BoxMesh.new()
	streak.size = Vector3(0.05, 0.05, 1.0)
	_streaks = _filling(240, 80.0, streak, preload("res://shaders/streak.gdshader"), func(_r): return 1.0)
	if Game.quality > 0:
		var cloud := _filling([0, 30, 46][Game.quality], 640.0, q, preload("res://shaders/cloudbank.gdshader"),
			func(r: RandomNumberGenerator): return r.randf_range(170.0, 420.0))
		cloud.render_priority = -20
		cloud.set_shader_parameter("noise", noise)
		cloud.set_shader_parameter("tint_a", s[1])
		cloud.set_shader_parameter("tint_b", s[2])
		cloud.set_shader_parameter("sun_color", s[4])
		cloud.set_shader_parameter("sun_dir", sun)
		cloud.set_shader_parameter("thick", 0.24 if space.data.has("haze") else 0.16)
	_ribbon = ImmediateMesh.new()
	var ti := MeshInstance3D.new()
	ti.mesh = _ribbon
	ti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ti.extra_cull_margin = 16000.0
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	tm.vertex_color_use_as_albedo = true
	tm.disable_fog = true
	ti.material_override = tm
	add_child(ti)
	_light = Build.light(self, Vector3.ZERO, Color(1.0, 0.7, 0.4), 0.0, 90.0)

## A jagged lump: gravel, or a scrap of somebody's hull.
static func _splinter(odd: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = odd
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var ring: Array[Vector3] = []
	for k in 5:
		var a := k * TAU / 5.0
		ring.append(Vector3(cos(a) * rng.randf_range(0.6, 1.1), rng.randf_range(-0.25, 0.25), sin(a) * rng.randf_range(0.6, 1.1)))
	var top := Vector3(0.2, rng.randf_range(0.5, 0.8), -0.1)
	var low := Vector3(-0.15, -rng.randf_range(0.5, 0.8), 0.1)
	for k in 5:
		for v in [ring[k], top, ring[(k + 1) % 5], ring[(k + 1) % 5], low, ring[k]]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

# ------------------------------------------------------------------ making things
func puff(at: Vector3, v: Vector3, life: float, size: float, color: Color, kind := 0.0, wait := 0.0) -> void:
	if _puffs.size() < MAX_PUFFS:
		_puffs.append([at, v, -wait, life, size, color, kind, randf(), Basis.IDENTITY])

## Fire that billows, cools and turns to smoke.
func fire(at: Vector3, v: Vector3, life: float, size: float, color := Color(1.0, 0.42, 0.12), wait := 0.0) -> void:
	puff(at, v, life, size, color, 1.0, wait)

## A shock wave: a ring that races outward, facing the way `up` points.
func ring(at: Vector3, up: Vector3, life: float, size: float, color: Color) -> void:
	if _puffs.size() < MAX_PUFFS:
		var b := Basis.looking_at(up, Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT)
		_puffs.append([at, Vector3.ZERO, 0.0, life, size, color, 2.0, 0.0, b])

func _any() -> Vector3:
	return Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()

func boom(at: Vector3, size: float, v := Vector3.ZERO) -> void:
	var near := at.distance_to(space.ship_pos())
	puff(at, v, 0.2, size * 13.0, Color(1.0, 0.85, 0.65, 0.8))
	for k in mini(18, int(6 + size * 2.5)):
		var d := _any()
		fire(at + d * size * randf_range(0.2, 1.5), v * 0.6 + d * randf_range(2.0, 8.0) * size, randf_range(0.8, 1.7), randf_range(4.0, 8.0) * size,
			[Color(1.0, 0.42, 0.12), Color(1.0, 0.3, 0.08), Color(1.0, 0.55, 0.2)][k % 3], k * 0.018)
	for k in mini(26, int(9 + size * 4.0)):
		puff(at, v + _any() * randf_range(30.0, 95.0), randf_range(0.35, 0.95), randf_range(0.7, 1.4) + size * 0.2, Color(1.0, 0.8, 0.42, 1.0))
	ring(at, _any(), 0.45 + size * 0.05, size * 30.0, Color(1.0, 0.7, 0.4, 0.7))
	if near < 700.0:
		Sfx.play_at("exp_large" if size > 2.0 else "exp_medium", at, 6.0 + size)
		space.shake(clampf(size * 0.16 * (1.0 - near / 500.0), 0.0, 0.6))
	if near < 600.0:
		for k in int(5 + size * 3.0):
			junk(at, v)
	if _light.light_energy < size * 6.0:
		_light.global_position = at
		_light.omni_range = 60.0 + size * 40.0
		_light.light_energy = 5.0 + size * 5.0

## Scraps of hull, tumbling away.
func junk(at: Vector3, v := Vector3.ZERO) -> void:
	if _shards.size() < MAX_SHARDS:
		_shards.append([at, v * 0.7 + _any() * randf_range(12.0, 48.0), _any(), 0.0, randf_range(1.6, 3.4), randf_range(0.4, 1.5)])

## Credits spill out and find their own way to the ship.
func spill(at: Vector3, worth: int, v := Vector3.ZERO) -> void:
	var n := clampi(worth / 5, 1, 8)
	for k in n:
		var each := worth / n + (1 if k < worth % n else 0)
		if _coins.size() >= MAX_COINS:
			Game.add_credits(each)
			continue
		var c: Node3D = _spare.pop_back() if not _spare.is_empty() else Models.place(self, "props/pick_coin", Vector3.ZERO, 0.0, 9.0, {},
			{"shadow": false, "glow": Color(1.0, 0.7, 0.2), "glow_energy": 1.2})
		c.visible = true
		c.global_position = at
		_coins.append([c, v * 0.5 + _any() * randf_range(10.0, 34.0), 0.0, each])

# ------------------------------------------------------------------ every frame
func step(delta: float) -> void:
	_step_coins(delta)
	_light.light_energy = move_toward(_light.light_energy, 0.0, delta * (10.0 + _light.light_energy * 4.0))
	_draw_shots()
	var i := 0
	while i < _puffs.size():
		var p: Array = _puffs[i]
		p[2] += delta
		if p[2] >= p[3]:
			_puffs[i] = _puffs.back()
			_puffs.pop_back()
			continue
		if p[2] > 0.0:
			p[0] += (p[1] as Vector3) * delta
			if p[6] > 0.5:
				p[1] *= maxf(0.0, 1.0 - delta * 1.6)
		i += 1
	var shown := 0
	for p in _puffs:
		if p[2] < 0.0:
			continue
		var q: float = p[2] / p[3]
		var grow := 0.55 + 0.7 * sqrt(q)
		if p[6] > 1.5:
			grow = 0.12 + 0.88 * (1.0 - (1.0 - q) * (1.0 - q))
		_puff_mm.set_instance_transform(shown, Transform3D((p[8] as Basis).scaled_local(Vector3.ONE * float(p[4]) * grow), p[0]))
		_puff_mm.set_instance_color(shown, p[5])
		_puff_mm.set_instance_custom_data(shown, Color(q, p[7], p[6], float(p[7]) * 6.0 + q * (float(p[7]) - 0.5)))
		shown += 1
	_puff_mm.visible_instance_count = shown
	i = 0
	while i < _shards.size():
		var s: Array = _shards[i]
		s[3] += delta
		if s[3] >= s[4]:
			_shards[i] = _shards.back()
			_shards.pop_back()
			continue
		s[0] += (s[1] as Vector3) * delta
		var k := 1.0 - smoothstep(0.7, 1.0, float(s[3]) / float(s[4]))
		_shard_mm.set_instance_transform(i, Transform3D(Basis(s[2], float(s[3]) * 7.0).scaled(Vector3(1.0, 0.35, 0.8) * float(s[5]) * k), s[0]))
		_shard_mm.set_instance_color(i, Color.WHITE)
		i += 1
	_shard_mm.visible_instance_count = _shards.size()
	var eye := space.cam.global_position
	for m in _drifting:
		m.set_shader_parameter("centre", eye)
	var l := space.vel.length()
	if l > 0.5:
		_streaks.set_shader_parameter("way", space.vel / l)
		_streaks.set_shader_parameter("stretch", clampf(l * 0.045, 0.3, 12.0))
		_streaks.set_shader_parameter("tint", Color(0.7, 0.82, 1.0, clampf(0.25 + l * 0.0022, 0.3, 0.75)))
	_draw_ribbons(delta)

func _step_coins(delta: float) -> void:
	for c in _coins.duplicate():
		c[2] += delta
		var n: Node3D = c[0]
		var to := space.ship_pos() - n.global_position
		var pull := smoothstep(0.35, 1.3, float(c[2]))
		c[1] = (c[1] as Vector3).lerp(to.normalized() * (space.vel.length() + 90.0 + float(c[2]) * 60.0), clampf(delta * 7.0 * pull, 0.0, 1.0))
		n.global_position += (c[1] as Vector3) * delta
		n.rotate_y(delta * 6.0)
		if to.length() < 9.0 + float(c[2]) * 2.0 or c[2] > 6.0:
			Game.add_credits(c[3])
			Sfx.play("coin", -9.0, randf_range(0.95, 1.12))
			puff(space.ship_pos() + to.normalized() * -4.0, space.vel, 0.18, 4.0, Color(1.0, 0.85, 0.4, 0.8))
			n.visible = false
			_spare.append(n)
			_coins.erase(c)

func _draw_shots() -> void:
	var shots := space.shots
	_shot_mm.visible_instance_count = shots.size()
	for i in shots.size():
		var s: Array = shots[i]
		var d := (s[1] as Vector3).normalized()
		var b := Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.97 else Vector3.RIGHT) * Basis(Vector3.RIGHT, PI * 0.5)
		var w := 3.0 if s[5] else 1.0
		_shot_mm.set_instance_transform(i, Transform3D(b.scaled_local(Vector3(w, 1.0 if s[3] == 0 else 0.7, w)), s[0]))
		_shot_mm.set_instance_color(i, [Color(1.2, 4.0, 5.0), Color(6.0, 1.7, 0.7), Color(5.0, 3.6, 1.2)][s[3]])

## Exhaust: two thin lines off the Tuppence's wingtips, and a coloured one behind every enemy, so that a dogfight can be read at a glance.
func _draw_ribbons(delta: float) -> void:
	_ribbon.clear_surfaces()
	if space.state in ["lane", "end"]:
		_wings = [PackedVector3Array(), PackedVector3Array()]
		return
	_ribbon_t += delta
	var fresh := _ribbon_t >= STEP
	if fresh:
		_ribbon_t = fmod(_ribbon_t, STEP)
	var rows := []
	var hot := clampf(absf(space.bank()) * 0.4, 0.05, 0.45) if not space.burning else 0.6
	for s in 2:
		var tip := space.ship.global_transform * (space.rig.basis * Vector3((7.1 if s == 0 else -7.1) * SpaceFlight.SHIP_SCALE, -0.45, 1.5))
		_wings[s] = _follow(_wings[s], tip, fresh)
		rows.append([_wings[s], Color(0.5, 0.85, 1.0, hot), 0.05])
	for f in space.foes:
		f.trail = _follow(f.trail, f.global_position - f.forward() * f.size() * 0.7, fresh)
		rows.append([f.trail, Color(1.0, 0.42, 0.22, 0.5) if f.kind != "ace" else Color(1.0, 0.25, 0.5, 0.75), f.size() * 0.085])
	var eye := space.cam.global_position
	var begun := false
	for r in rows:
		var pts: PackedVector3Array = r[0]
		if pts.size() < 3:
			continue
		if not begun:
			_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var last := pts.size() - 1
		for k in pts.size():
			var fade := 1.0 - float(k) / last
			var along := pts[maxi(k - 1, 0)] - pts[mini(k + 1, last)]
			var off := eye.distance_to(pts[k])
			var wide := along.cross(eye - pts[k]).normalized() * minf(float(r[2]) * (0.35 + fade), off * 0.004)
			var c := Color(r[1], (r[1] as Color).a * fade * fade * clampf(off / 14.0 - 0.3, 0.0, 1.0))
			_ribbon.surface_set_color(c)
			if k == 0 and begun:
				_ribbon.surface_add_vertex(pts[k] + wide)
				_ribbon.surface_set_color(c)
			_ribbon.surface_add_vertex(pts[k] + wide)
			_ribbon.surface_set_color(c)
			_ribbon.surface_add_vertex(pts[k] - wide)
			if k == last:
				_ribbon.surface_set_color(c)
				_ribbon.surface_add_vertex(pts[k] - wide)
		begun = true
	if begun:
		_ribbon.surface_end()

func _follow(pts: PackedVector3Array, at: Vector3, fresh: bool) -> PackedVector3Array:
	if pts.is_empty() or fresh:
		pts.insert(0, at)
		if pts.size() > TRAIL:
			pts.resize(TRAIL)
	else:
		pts[0] = at
	return pts

func clear() -> void:
	for c in _coins:
		(c[0] as Node3D).queue_free()
	_coins.clear()
	_puffs.clear()
	_shards.clear()
