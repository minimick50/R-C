class_name Siege
extends Node3D
## Waves of robots that come for a place. Give it the waves, a list of kinds each; it brings the next when few are left and
## says when the last one is down. If Jax walks off or is beaten it starts again from the top.

signal wave(number: int)
signal won
signal lost

var waves: Array = []
var gates: Array = []            # where they come from
var reach := 45.0                # how far Jax may go
var spread := 3.0                # how far from a gate they may appear: keep it small where there are walls about
var running := false
var number := -1
var foes: Array = []
var _player: Player
var _gap := 0.0

func start() -> void:
	if running:
		return
	running = true
	number = -1
	foes.clear()
	_gap = 0.5
	_player = get_tree().get_first_node_in_group("player") as Player

func stop() -> void:
	running = false
	for e in foes:
		if is_instance_valid(e):
			e.queue_free()
	foes.clear()

func left() -> int:
	foes = foes.filter(func(e): return is_instance_valid(e) and not e._dead)
	return foes.size()

func _process(delta: float) -> void:
	if not running:
		return
	if _player.dead or _player.global_position.distance_to(global_position) > reach:
		stop()
		lost.emit()
		return
	if left() > (1 if number < waves.size() - 1 else 0):
		return
	_gap -= delta
	if _gap > 0.0:
		return
	_gap = 1.6
	number += 1
	if number >= waves.size():
		running = false
		won.emit()
		return
	wave.emit(number)
	var i := 0
	for kind in waves[number]:
		var big := String(kind).begins_with("*")
		var g: Vector3 = gates[(i + number) % gates.size()]
		var p := g + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread))
		p.y = maxf(p.y, Terrain.height_at(p.x, p.z)) + 0.5
		var e := Enemy.create(String(kind).trim_prefix("*"), p + Vector3.UP * (4.0 if kind in ["hornet", "paperwing"] else 0.0), big)
		get_parent().add_child(e)
		e.global_position = e.home
		e.active = true
		e.aggro_range = 90.0
		FX.flash(p + Vector3.UP, Color(1.0, 0.6, 0.3), 1.2, 0.25)
		foes.append(e)
		i += 1
