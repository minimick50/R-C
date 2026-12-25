class_name Weld
extends Node3D
## Makes one piece of many. The levels are put together from thousands of boards, posts, slabs and lamps, and each was handed to
## the graphics card on its own. A little after a level is up, everything of one material in one neighbourhood becomes a single
## mesh. Where on its own board every corner used to be travels along in the vertices, so the grain, the joints and the worn edges
## stay exactly where they were. Small plants that are all alike become one batch.
##
## What moves in one piece, a rolling log or a thing to pick up, and what a script keeps hold of as a whole, is joined within itself
## and goes on moving, turning and hiding as before. Each neighbourhood, and each such thing, then gets one shadow for all its colours.
##
## Only what will never change is touched: no piece that a script keeps hold of, none with a name or in a group, none that is
## part of somebody alive, and none that is seen to change while it is watched for a moment first.

const CELL := 30.0
const PLAIN := 200               # triangles below which a piece is simple enough already
const RINGS := [60.0, 100.0]     # small pieces stop being drawn at these distances, as they did when they were loose
const BIG := 45.0                # already a large piece: better left to be hidden on its own
const WATCH := 75                # frames
const ALIVE := ["boss", "enemy", "npc", "player", "pip"]

static var _mats := {}
static var wait := false          # tools/dev/same_test.gd looks at a level before and after

var pieces := 0                  # how many there were, and how many there are now
var welds := 0
var finished := false
enum Stage {WAITING, TIDYING, ASKING, CHOOSING, WATCHING, JOINING, SHADING, DONE}
var _stage := Stage.WAITING
var _frames := 0
var _todo: Array = []
var _seen := {}
var _piles: Array = []           # [what they have in common, the pieces]
var _seam: Seam
var _held := {}
var _dark := {}                  # neighbourhood or thing -> what is to cast its shadow in one piece
var _thinning: Array = []        # [task, piece, who is to wear it]
static var _fields := {}         # script -> the names of the variables in it that could hold something

static func run(scene: Node) -> void:
	if scene == null or not (scene is Node3D) or not ("player" in scene) or scene.has_node("Weld"):
		return
	var w := Weld.new()
	w.name = "Weld"
	scene.add_child(w)

## A step or a few every frame, never a long wait with things in hand, so that a level can close at any moment.
func _process(_delta: float) -> void:
	_wear_thinned()
	if _stage == Stage.WAITING:
		_frames += 1
		var d := get_parent().get_node_or_null("Dressing") as Dressing
		if _frames > 600 or _frames > 40 and (d == null or d.finished) and get_parent().has_meta("leafy"):
			# Everything has been put down and nothing is stuck together yet: the moment to straighten things out
			_stage = Stage.TIDYING
			_tidy()
		return
	if _stage == Stage.TIDYING:
		return
	if _stage == Stage.WATCHING:
		_frames += 1
		if _frames > WATCH and not wait:
			_sort()
			_stage = Stage.JOINING
		return
	if _stage == Stage.DONE:
		if _thinning.is_empty():
			set_process(false)
		return
	Chores.begin()
	while _stage != Stage.WATCHING and _stage != Stage.DONE:
		match _stage:
			Stage.ASKING: _ask()
			Stage.CHOOSING: _choose()
			Stage.JOINING: _join()
			Stage.SHADING: _shade()
		if Chores.due():
			return

func _tidy() -> void:
	if not await Tidy.clutter(get_parent()):
		return
	Tidy.run(get_parent())
	if is_instance_valid(Townsfolk.here):
		Townsfolk.here.look_again()
	_todo = get_tree().root.find_children("*", "", true, false)
	_todo.append(get_tree().root)
	_stage = Stage.ASKING

## Who holds on to what.
func _ask() -> void:
	if _todo.is_empty():
		_todo = get_parent().find_children("*", "MeshInstance3D", true, false)
		_stage = Stage.CHOOSING
		return
	var n: Variant = _todo.pop_back()
	if not is_instance_valid(n) or n == self:
		return
	if n.get_script() != null:
		_look_in(n)
	for k in n.get_meta_list():
		_note(n.get_meta(k), 0)

func _choose() -> void:
	if _todo.is_empty():
		_held.clear()
		_frames = 0
		Underfoot.work()
		_stage = Stage.WATCHING
		return
	var m: Variant = _todo.pop_back()
	if not is_instance_valid(m) or not m.is_inside_tree():
		return
	Underfoot.learn(m)
	var home := _home(m, get_parent())
	if home:
		_seen[m] = [_within(home, m), m.material_override, m.mesh, m.cast_shadow, m.visibility_range_end, home]

## Where a piece is, as seen from what it belongs to.
func _within(home: Node3D, m: Node3D) -> Transform3D:
	return m.global_transform if home == get_parent() else home.global_transform.affine_inverse() * m.global_transform

## What moves is worked out from two places far from the middle of the world, and comes out a hair different every time.
func _same(home: Node3D, a: Transform3D, b: Transform3D) -> bool:
	if home == get_parent():
		return a == b
	return a.origin.distance_to(b.origin) < 0.002 and a.basis.x.distance_to(b.basis.x) + a.basis.y.distance_to(b.basis.y) + a.basis.z.distance_to(b.basis.z) < 0.006

## Those that did not change while they were watched, by material and neighbourhood.
func _sort() -> void:
	var piles := {}
	for m in _seen:
		if not is_instance_valid(m) or not m.is_inside_tree() or not m.is_visible_in_tree() or m.get_child_count() > 0:
			continue
		var was: Array = _seen[m]
		var home: Node3D = was[5] if is_instance_valid(was[5]) else null
		if home == null or not _same(home, _within(home, m), was[0]) or m.material_override != was[1] or m.mesh != was[2] or m.cast_shadow != was[3] or m.visibility_range_end != was[4]:
			continue
		var at: Vector3 = (m as MeshInstance3D).global_position
		var far: float = m.visibility_range_end
		var ring := 0.0 if far <= 0.0 else (RINGS[0] if far <= RINGS[0] else (RINGS[1] if far <= RINGS[1] else snappedf(far, 40.0)))
		var plant: bool = (m.material_override as ShaderMaterial).shader == Foliage.foliage_shader
		var key := [m.material_override, m.cast_shadow, ring, m.layers, Vector3i((at / CELL).floor()) if home == get_parent() else home,
			m.mesh if plant else null,
			Vector3i.ZERO if home == get_parent() else Vector3i((home.to_local(at) / CELL).round())]
		if not piles.has(key):
			piles[key] = []
		piles[key].append(m)
	_seen.clear()
	for key in piles:
		# One alone stays as it is, but its shadow can still be part of the one that everything round it casts
		if piles[key].size() >= (3 if key[5] else (1 if key[1] == GeometryInstance3D.SHADOW_CASTING_SETTING_ON else 2)):
			_piles.append([key, piles[key]])

## The next piece of the pile in hand, or the next pile.
func _join() -> void:
	if _seam == null:
		if _piles.is_empty():
			_stage = Stage.SHADING
			return
		var next: Array = _piles.pop_back()
		var pile: Array = next[1].filter(func(m): return is_instance_valid(m) and m.is_inside_tree())
		var key: Array = next[0]
		if pile.size() < (3 if key[5] else 1) or not _stands(key[4]):
			return
		var mid := (Vector3(key[4]) + Vector3.ONE * 0.5) * CELL if typeof(key[4]) == TYPE_VECTOR3I else Vector3.ZERO
		if key[5]:
			_put(_flock(pile, _from(key[4], mid)), key, pile, mid)
			return
		_seam = Seam.new()
		_seam.key = key
		_seam.pile = pile
		_seam.mid = mid
		return
	if _seam.done < _seam.pile.size():
		var m: Variant = _seam.pile[_seam.done]
		_seam.done += 1
		if is_instance_valid(m) and _stands(_seam.key[4]):
			_seam.add(m, _from(_seam.key[4], _seam.mid))
		return
	if _stands(_seam.key[4]):
		var one: MeshInstance3D = _seam.pile[0] if is_instance_valid(_seam.pile[0]) else null
		if _seam.pile.size() > 1:
			one = _seam.close(self)
			_put(one, _seam.key, _seam.pile, _seam.mid)
		if _seam.key[1] == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			var of := [_seam.key[4], _seam.key[3], _seam.key[6]]
			if not _dark.has(of):
				_dark[of] = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array(), [], _seam.key[2]]
			var d: Array = _dark[of]
			var first: int = d[0].size()
			d[0].append_array(_seam.v)
			d[1].append_array(_seam.nrm)
			for i in _seam.ids:
				d[2].append(first + i)
			d[3].append(one)
			d[4] = 0.0 if d[4] <= 0.0 or _seam.key[2] <= 0.0 else maxf(d[4], _seam.key[2])
	_seam = null

## From the world into where a neighbourhood has its middle, or into the thing that the pieces belong to, which may be on the move.
static func _from(where: Variant, mid: Vector3) -> Transform3D:
	return Transform3D(Basis(), -mid) if typeof(where) == TYPE_VECTOR3I else (where as Node3D).global_transform.affine_inverse()

## Whether a neighbourhood (always) or a thing (while it has not been taken away) is still there.
static func _stands(where: Variant) -> bool:
	return typeof(where) == TYPE_VECTOR3I or is_instance_valid(where)

## The sun's shadow has no colours: what was joined by colour casts it as one.
func _shade() -> void:
	if _dark.is_empty():
		finished = true
		_stage = Stage.DONE
		return
	var of: Array = _dark.keys()[0]
	var d: Array = _dark[of]
	_dark.erase(of)
	var joined: Array = d[3].filter(func(m): return is_instance_valid(m))
	if joined.size() < 2 or joined.size() < d[3].size() or not _stands(of[0]):
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = d[0]
	arr[Mesh.ARRAY_NORMAL] = d[1]
	arr[Mesh.ARRAY_INDEX] = d[2]
	var one := MeshInstance3D.new()
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	one.mesh = shape
	one.name = "Shade"
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	one.layers = of[1]
	if d[4] > 0.0:
		one.visibility_range_end = d[4]
	if typeof(of[0]) == TYPE_VECTOR3I:
		add_child(one)
		one.global_position = (Vector3(of[0]) + Vector3.ONE * 0.5) * CELL
	else:
		(of[0] as Node3D).add_child(one, false, Node.INTERNAL_MODE_BACK)
	if d[2].size() > PLAIN * 3 and DisplayServer.get_name() != "headless":
		_thin(one, arr, 0)
	for m in joined:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _put(one: GeometryInstance3D, key: Array, pile: Array, mid: Vector3) -> void:
	one.material_override = key[0] if key[5] or (key[0] as ShaderMaterial).shader != Surf.SHADER else _baked(key[0])
	one.cast_shadow = key[1]
	one.layers = key[3]
	if key[2] > 0.0:
		one.visibility_range_end = key[2]
	if typeof(key[4]) == TYPE_VECTOR3I:
		add_child(one)
		one.global_position = mid
	else:
		(key[4] as Node3D).add_child(one, false, Node.INTERNAL_MODE_BACK)
	pieces += pile.size()
	welds += 1
	for m in pile:
		if is_instance_valid(m):
			m.queue_free()

# ------------------------------------------------------------------ what may be touched
## Everything a script has in its variables, however deep in lists it is.
func _look_in(o: Object) -> void:
	var k: Script = o.get_script()
	if not _fields.has(k):
		var names := []
		for p in o.get_property_list():
			if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and p["type"] in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY, TYPE_NIL]:
				names.append(p["name"])
		_fields[k] = names
	for n in _fields[k]:
		_note(o.get(n), 0)

func _note(v: Variant, deep: int) -> void:
	if deep > 5:
		return
	match typeof(v):
		TYPE_OBJECT:
			if not is_instance_valid(v):
				return
			if v is Node:
				_held[v] = true
			elif v is RefCounted and v.get_script() != null and not _held.has(v):
				_held[v] = true
				_look_in(v)
		TYPE_ARRAY:
			var a: Array = v
			if a.is_typed() and a.get_typed_builtin() != TYPE_OBJECT and a.get_typed_builtin() != TYPE_ARRAY and a.get_typed_builtin() != TYPE_DICTIONARY and a.get_typed_builtin() != TYPE_NIL:
				return
			for x in a:
				_note(x, deep + 1)
		TYPE_DICTIONARY:
			for x in v:
				_note(x, deep + 1)
				_note(v[x], deep + 1)

## What this piece belongs to: the level, if it never moves; otherwise the nearest thing above it that a script holds on to or that moves in
## one piece; nothing, if it has to be left alone.
func _home(m: MeshInstance3D, scene: Node3D) -> Node3D:
	if m.mesh == null or m.get_script() != null or m.get_child_count() > 0 or m.skin != null or m.mesh.get_surface_count() != 1 or not m.is_visible_in_tree():
		return null
	var s := m.material_override as ShaderMaterial
	if s == null or _held.has(m):
		return null
	if s.shader == Surf.SHADER:
		if not Surf.shared(s) or int(s.get_shader_parameter("mode")) != 0:
			return null
	elif not (s.shader in [Surf.GLOW, Surf.CRYSTAL] and Surf.shared(s) or s.shader == Surf.PANE or s.shader == Foliage.foliage_shader):
		return null
	if m.transparency > 0.0 or m.visibility_range_begin > 0.0 or not String(m.name).begins_with("@") or m.global_basis.determinant() <= 0.0:
		return null
	if m.mesh.get_aabb().size.length() * m.global_basis.get_scale().x > BIG:
		return null
	for g in m.get_groups():
		if g != "house" and not String(g).begins_with("_"):
			return null
	var home: Node3D = null
	var p := m.get_parent()
	while p != null and p != scene:
		if not p is Node3D or p is CharacterBody3D or p is Skeleton3D or p is BoneAttachment3D or p is Townsfolk or p is Wildlife or p is Traffic or p is NPC or p is Weld:
			return null
		var land: bool = (p.get_parent() == scene or p.get_parent() is Frontier) and p.get_script() != null and not p is PhysicsBody3D and not p is Pickup \
			and (not _held.has(p) or p is Frontier)
		var apart: bool = not land and (_held.has(p) or p.get_script() != null) or p is AnimatableBody3D or p is RigidBody3D or p is Area3D
		for g in p.get_groups():
			if g in ALIVE:
				return null
			apart = apart or g != "house" and not String(g).begins_with("_")
		if p.get_script() == null:
			for c in p.get_children():
				if c is AnimationPlayer:
					return null
				apart = apart or c is Turning or c is Swaying
		if apart and home == null:
			home = p
		p = p.get_parent()
	return home if home else scene

# ------------------------------------------------------------------ the joining
static func _baked(m: ShaderMaterial) -> ShaderMaterial:
	if not _mats.has(m):
		var d := m.duplicate() as ShaderMaterial
		d.set_shader_parameter("mode", 2)
		_mats[m] = d
	return _mats[m]

## One mesh in the making.
class Seam extends RefCounted:
	var key: Array
	var pile: Array
	var mid: Vector3
	var done := 0
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var was := PackedVector3Array()
	var way := PackedVector3Array()
	var ids := PackedInt32Array()
	var mids := PackedFloat32Array()      # for windows: the middle of its own pane, for every corner

	func add(m: MeshInstance3D, from_world: Transform3D) -> void:
		var a: Array = m.mesh.surface_get_arrays(0)
		var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var pn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var t := m.global_transform
		var s := t.basis.get_scale().abs()
		t = from_world * t
		var from := v.size()
		v.append_array(t * pv)
		if t.basis.get_scale().is_equal_approx(Vector3.ONE):
			nrm.append_array(Transform3D(t.basis, Vector3.ZERO) * pn)
		else:
			var nb := t.basis.inverse().transposed()
			for q in pn:
				nrm.append((nb * q).normalized())
		if a[Mesh.ARRAY_TEX_UV] != null:
			uv.append_array(a[Mesh.ARRAY_TEX_UV])
		if a[Mesh.ARRAY_TEX_UV2] != null:
			uv2.append_array(a[Mesh.ARRAY_TEX_UV2])
		uv.resize(v.size())
		uv2.resize(v.size())
		if (key[0] as ShaderMaterial).shader == Surf.PANE:
			for i in pv.size():
				mids.append_array([t.origin.x, t.origin.y, t.origin.z, 1.0])
		else:
			was.append_array(Transform3D(Basis.from_scale(s), Vector3.ZERO) * pv)
			way.append_array(pn)
		if a[Mesh.ARRAY_INDEX] == null:
			for i in pv.size():
				ids.append(from + i)
		else:
			for i in a[Mesh.ARRAY_INDEX] as PackedInt32Array:
				ids.append(from + i)

	func close(w: Weld) -> MeshInstance3D:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nrm
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_CUSTOM0] = was.to_byte_array().to_float32_array() if mids.is_empty() else mids
		arr[Mesh.ARRAY_CUSTOM1] = (way if mids.is_empty() else nrm).to_byte_array().to_float32_array()
		arr[Mesh.ARRAY_INDEX] = ids
		var out := ArrayMesh.new()
		var flags := ((Mesh.ARRAY_CUSTOM_RGB_FLOAT if mids.is_empty() else Mesh.ARRAY_CUSTOM_RGBA_FLOAT) << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
		var one := MeshInstance3D.new()
		one.mesh = out
		if ids.size() > PLAIN * 3 and DisplayServer.get_name() != "headless":
			w._thin(one, arr, flags)
		return one

## The models came with simpler versions of themselves for far away, and joining them loses those. The joined piece gets its own,
## worked out on another core, and nobody waits for it.
func _thin(one: MeshInstance3D, arr: Array, flags: int) -> void:
	var piece := ImporterMesh.new()
	piece.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, null, "", flags)
	var task := WorkerThreadPool.add_task(piece.generate_lods.bind(60.0, 25.0, []))
	_thinning.append([task, piece, one])

func _wear_thinned() -> void:
	for i in range(_thinning.size() - 1, -1, -1):
		var job: Array = _thinning[i]
		if WorkerThreadPool.is_task_completed(job[0]):
			WorkerThreadPool.wait_for_task_completion(job[0])
			_thinning.remove_at(i)
			if is_instance_valid(job[2]):
				job[2].mesh = job[1].get_mesh()
			return

func _exit_tree() -> void:
	Underfoot.forget()
	for job in _thinning:
		WorkerThreadPool.wait_for_task_completion(job[0])
	_thinning.clear()

static func _flock(pile: Array, from_world: Transform3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = pile[0].mesh
	mm.instance_count = pile.size()
	for i in pile.size():
		mm.set_instance_transform(i, from_world * (pile[i] as Node3D).global_transform)
	var one := MultiMeshInstance3D.new()
	one.multimesh = mm
	return one
