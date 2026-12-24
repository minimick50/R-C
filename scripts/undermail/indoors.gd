class_name Indoors
extends RefCounted
## Being inside somewhere: an old sorting station, the Tuppence. The place itself stands far above the world, out of everybody's
## way. While Jax is in it the world stands still and is not drawn, the ground is the place's own floor, the air is its own,
## and a save puts him back outside the door.

static var outside := Vector3.INF      # where he went in, or INF when he is out of doors
static var surface := Callable()       # how high the ground is out there

var w: Node3D
var _kept: Array = []
var _env: Environment
var _check := [Vector3.ZERO, 0.0]
var _tune := ""
var _cool := 0.0

## Where to write down that Jax is, for a save.
static func spot(p: Player) -> Vector3:
	return p.global_position if outside == Vector3.INF else outside

## `stay`: the nodes of the level that go on as they are. `ground`: how high the floor is at (x, z).
func go_in(level: Node3D, stay: Array, door: Vector3, ground: Callable, air: Environment) -> void:
	w = level
	outside = door
	_tune = Sfx.tune()
	_check = [w.get("checkpoint"), w.get("checkpoint_yaw")]
	_kept.clear()
	for n in w.get_children():
		if n is Node3D and not (n in stay) and n != w.player and n != w.get("pip"):
			_kept.append([n, (n as Node3D).visible, n.process_mode])
			(n as Node3D).visible = false
			n.process_mode = Node.PROCESS_MODE_DISABLED
	surface = Terrain.height_override
	Terrain.height_override = ground
	_run(false)
	Grade.weather(Game.location, false)
	for e in w.get_tree().get_nodes_in_group("_env"):
		_env = e.environment
		e.environment = air

## Everything out there as it was. The caller moves Jax and clears the place away.
func come_out() -> void:
	outside = Vector3.INF
	for k in _kept:
		if is_instance_valid(k[0]):
			(k[0] as Node3D).visible = k[1]
			k[0].process_mode = k[2]
	_kept.clear()
	Terrain.height_override = surface
	_run(true)
	Grade.weather(Game.location)
	for e in w.get_tree().get_nodes_in_group("_env"):
		e.environment = _env
	w.player.postmark_locked = false
	w.set("checkpoint", _check[0])
	w.set("checkpoint_yaw", _check[1])
	w.set("_launching", false)
	Sfx.set_music(_tune)

func _run(on: bool) -> void:
	w.set_process(on)
	w.set_physics_process(on)

## What the level would do every frame, for as long as it is stopped.
func tick(delta: float, busy: bool) -> void:
	_cool = 0.25 if w.dialogue.active or w.menus.is_open() else _cool - delta
	w.player.controls_enabled = _cool <= 0.0 and not busy
	w.player.postmark_locked = true

func restart_at(at: Vector3, yaw: float) -> void:
	w.set("checkpoint", at)
	w.set("checkpoint_yaw", yaw)

## The level is closing with him still inside.
static func forget() -> void:
	outside = Vector3.INF
