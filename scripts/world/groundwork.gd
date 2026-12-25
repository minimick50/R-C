class_name Groundwork
## The ground of a world as one sheet: `res` squares a side, worked out a row at a time by however many processor cores there are. What it asks
## for the height and the colour of a place must only look things up, since several rows are asked for at once.

var res := 0
var x0 := 0.0
var z0 := 0.0
var step := 1.0
var beyond := false              # whether it looks past its own edge for the slope there, as one that joins on to another must
var height: Callable
var tone: Callable                # (x, z, height, how level it is, 0 to 1) -> Color
var _heights: Array[PackedFloat32Array] = []
var _normals: Array[PackedVector3Array] = []
var _colors: Array[PackedColorArray] = []
static var _index := {}           # res -> the corners of its triangles, the same for every sheet of that size

## Returns the mesh, and the triangles for something solid of the same shape. x and z: its first corner (not as a Vector2, which would round them).
static func sheet(res_: int, x: float, z: float, step_: float, height_: Callable, tone_: Callable, beyond_ := false) -> Dictionary:
	var g := Groundwork.new()
	g.res = res_
	g.x0 = x
	g.z0 = z
	g.step = step_
	g.height = height_
	g.tone = tone_
	g.beyond = beyond_
	return g._make()

func _make() -> Dictionary:
	var n := res + 1
	# Once from here, so that whatever is set up the first time it is asked for is there before the others ask. A border one square wide all round
	height.call(x0, z0)
	_heights.resize(n + 2)
	_normals.resize(n)
	_colors.resize(n)
	_together(_row, n + 2)
	if not beyond:
		_heights[0] = _heights[1]
		_heights[n + 1] = _heights[n]
	tone.call(x0, z0, _heights[1][1], 1.0)
	_together(_dress, n)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	verts.resize(n * n)
	for iz in n:
		var row := _heights[iz + 1]
		var z := z0 + iz * step
		for ix in n:
			verts[iz * n + ix] = Vector3(x0 + ix * step, row[ix + 1], z)
		normals.append_array(_normals[iz])
		colors.append_array(_colors[iz])
	var index := _corners(res)
	var faces := PackedVector3Array()
	faces.resize(index.size())
	for i in index.size():
		faces[i] = verts[index[i]]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return {"mesh": mesh, "faces": faces}

func _together(job: Callable, many: int) -> void:
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(job, many, -1, true, "ground"))

func _row(i: int) -> void:
	var n := res + 3
	if not beyond and (i == 0 or i == n - 1):
		return
	var row := PackedFloat32Array()
	row.resize(n)
	var z := z0 + (i - 1) * step
	for ix in range(0 if beyond else 1, n if beyond else n - 1):
		row[ix] = height.call(x0 + (ix - 1) * step, z)
	if not beyond:
		row[0] = row[1]
		row[n - 1] = row[n - 2]
	_heights[i] = row

func _dress(iz: int) -> void:
	var n := res + 1
	var here := _heights[iz + 1]
	var above := _heights[iz]
	var below := _heights[iz + 2]
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	normals.resize(n)
	colors.resize(n)
	var z := z0 + iz * step
	for ix in n:
		var k := ix + 1
		normals[ix] = Vector3(here[k - 1] - here[k + 1], 2.0 * step, above[k] - below[k]).normalized()
		colors[ix] = tone.call(x0 + ix * step, z, here[k], normals[ix].y)
	_normals[iz] = normals
	_colors[iz] = colors

static func _corners(res_: int) -> PackedInt32Array:
	if not _index.has(res_):
		var n := res_ + 1
		var out := PackedInt32Array()
		out.resize(res_ * res_ * 6)
		var i := 0
		for iz in res_:
			for ix in res_:
				var a := iz * n + ix
				for c in [a, a + 1, a + n, a + 1, a + n + 1, a + n]:
					out[i] = c
					i += 1
		_index[res_] = out
	return _index[res_]
