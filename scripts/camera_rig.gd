extends Node3D
## Third-person orbit camera with collision.

var target: Node3D
var yaw := 0.0
var pitch := -0.35
var distance := 9.0
var height := 1.6
var orbit_mode := false   # title-screen slow orbit
var auto_follow_heading := false
var follow_heading := 0.0
var idle_look := 10.0
var sensitivity := 1.0
var invert_y := false
var shake := 0.0
var lock_target: Node3D = null
var zoom := 0.0
var zooming := false
var aiming := false
var aim := 0.0

var spring: SpringArm3D
var cam: Camera3D


func _ready() -> void:
	spring = SpringArm3D.new()
	spring.collision_mask = 1 | 32
	spring.margin = 0.3
	var sh := SphereShape3D.new()
	sh.radius = 0.3
	spring.shape = sh
	add_child(spring)
	cam = Camera3D.new()
	cam.fov = 65.0
	cam.far = 900.0
	spring.add_child(cam)
	cam.make_current()


func _unhandled_input(event: InputEvent) -> void:
	if orbit_mode:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var zs := lerpf(1.0, 0.25, zoom)
		yaw -= event.relative.x * 0.004 * sensitivity * zs
		pitch -= event.relative.y * 0.003 * sensitivity * zs * (-1.0 if invert_y else 1.0)
		idle_look = 0.0
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(distance - 0.8, 4.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(distance + 0.8, 22.0)
		elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if not target:
		return
	idle_look += delta
	if orbit_mode:
		yaw += delta * 0.08
		pitch = -0.3
	else:
		var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		if look.length() > 0.0:
			var zs := lerpf(1.0, 0.25, zoom)
			yaw -= look.x * 2.5 * delta * zs
			pitch -= look.y * 1.8 * delta * zs * (-1.0 if invert_y else 1.0)
			idle_look = 0.0
		if lock_target != null and is_instance_valid(lock_target):
			var to_t := lock_target.global_position - target.global_position
			to_t.y = 0.0
			if to_t.length() > 0.5:
				yaw = lerp_angle(yaw, atan2(-to_t.x, -to_t.z), clampf(6.0 * delta, 0.0, 1.0))
				pitch = lerpf(pitch, -0.32, clampf(2.0 * delta, 0.0, 1.0))
			idle_look = 0.0
		elif auto_follow_heading and idle_look > 1.5:
			yaw = lerp_angle(yaw, follow_heading, clampf(1.5 * delta, 0.0, 1.0))
	zoom = move_toward(zoom, 1.0 if zooming else 0.0, delta * 4.0)
	aim = move_toward(aim, 1.0 if aiming else 0.0, delta * 6.0)
	pitch = clampf(pitch, -1.25, maxf(lerpf(-0.04, 0.45, zoom), 0.5 * aim))
	cam.fov = lerpf(lerpf(65.0, 54.0, aim), 16.0, zoom)
	cam.far = lerpf(900.0, 2600.0, zoom)
	var goal := target.global_position + Vector3.UP * (height + 0.15 * aim)
	global_position = global_position.lerp(goal, clampf(10.0 * delta, 0.0, 1.0))
	rotation = Vector3(0, yaw, 0)
	spring.rotation = Vector3(pitch, 0, 0)
	spring.spring_length = lerpf(spring.spring_length, lerpf(lerpf(distance, 2.9, aim), 0.6, zoom), clampf((12.0 if zooming or aiming else 4.0) * delta, 0.0, 1.0))
	shake = maxf(shake - delta * 1.5, 0.0)
	cam.h_offset = randf_range(-1, 1) * shake * 0.4 + 0.85 * aim
	cam.v_offset = randf_range(-1, 1) * shake * 0.4


func snap() -> void:
	if target:
		global_position = target.global_position + Vector3.UP * height
	spring.spring_length = distance
