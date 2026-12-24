class_name Knock
extends Node3D
## Something to hit: a lever, a bell, a jammed wheel. Tells `on_hit` about it, once or every time. `only` keeps it to one kind of
## blow (the start of its name, such as "hammer"); anything else just sparks.

var on_hit := Callable()
var only := ""
var once := true
var done := false
var hit_radius := 1.0
var hint := ""                   # what Pip says when it is hit with the wrong thing
var _quiet := 0.0

static func make(parent: Node3D, pos: Vector3, r: float, act: Callable, opts := {}) -> Knock:
	var k := Knock.new()
	k.on_hit = act
	k.hit_radius = r
	k.only = opts.get("only", "")
	k.once = opts.get("once", true)
	k.hint = opts.get("hint", "")
	parent.add_child(k)
	k.global_position = pos
	k.add_to_group("damageable")
	var body := StaticBody3D.new()
	body.collision_layer = 8
	body.collision_mask = 0
	k.add_child(body)
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	cs.shape = s
	body.add_child(cs)
	return k

func _process(delta: float) -> void:
	_quiet = maxf(0.0, _quiet - delta)

func take_damage(_amount: float, _from: Vector3, kind := "") -> void:
	if (done and once) or _quiet > 0.0:
		return
	if only != "" and not kind.begins_with(only):
		FX.sparks(global_position, Color(1.0, 0.8, 0.5), 5, 3.0)
		_quiet = 0.2
		if hint != "":
			Game.say("Pip", hint)
			_quiet = 5.0
		return
	done = true
	_quiet = 0.35
	on_hit.call()
