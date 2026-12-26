class_name NPC
extends Node3D
## A townsperson or story character. Faces the player when nearby and shows a quest marker above the head.

static var speaker: Node3D     # whoever has the word in a conversation: everyone standing by looks at them
var npc_id := ""
var display_name := ""
var title := ""
var model: Humanoid
var interact_point: Interactable
var wander := false
var _home := Vector3.ZERO
var _target := Vector3.ZERO
var _wait := 0.0
var _path := PackedVector3Array()
var _base_yaw := 0.0
var _pace := 1.4
var _marker: Label3D
var _name_label: Label3D
static var tags := true       # their names over their heads; not while a scene is on
var _mark_y := 2.75
var _turning := false
var _player: Node3D
var _stood := Vector3.INF       # the last place that Tidy has looked at
var marker_check: Callable   # returns "!" "?" or ""

static func create(parent: Node, id: String, p_name: String, p_title: String, pos: Vector3, yaw_deg: float, style: Dictionary, on_talk: Callable) -> NPC:
	var n := NPC.new()
	n.npc_id = id
	n.display_name = p_name
	n.title = p_title
	n.position = pos
	n._base_yaw = deg_to_rad(yaw_deg)
	parent.add_child(n)
	n.model = Humanoid.new()
	n.add_child(n.model)
	n.model.build(Cast.style(p_name, style))
	n.model.rotation.y = n._base_yaw
	n._pace = n.model.stroll()
	var body := StaticBody3D.new()
	n.add_child(body)
	Build.collider_cyl(body, 0.5 if n.model.look.get("frame") == "big" else 0.35, 1.8, Vector3(0, 0.9, 0))
	if p_name != "":
		n._name_label = Build.label(n, p_name if p_title == "" else "%s\n%s" % [p_name, p_title], Vector3(0, 2.25, 0), Color(1, 1, 1), 36)
		n._name_label.visible = false
		n._marker = Build.label(n, "", Vector3(0, 2.75, 0), Color(1.0, 0.85, 0.2), 110)
		n.interact_point = Interactable.create(n, Vector3(0, 1.0, 0), "Talk to " + p_name, on_talk, 3.0)
	var tall := n.model.tall * n.model.scale.y
	if n._name_label:
		n._name_label.position.y = tall + 0.2
		n._mark_y = tall + 0.7
	n.add_to_group("npc")
	n._home = pos
	n._target = pos
	return n

func _process(delta: float) -> void:
	if _player == null:
		var ps := get_tree().get_nodes_in_group("player")
		if ps.is_empty():
			return
		_player = ps[0]
	var to := _player.global_position - global_position
	var d := to.length()
	var moving := false
	if wander and d > 6.0 and not model.talking:
		_wait -= delta
		var tw := _target - position
		tw.y = 0
		if tw.length() > 0.3:
			position += tw.normalized() * _pace * delta
			position.y = lerpf(position.y, Townsfolk.here.floor_at(position) if Townsfolk.here else _target.y, clampf(delta * 12.0, 0.0, 1.0))
			model.rotation.y = lerp_angle(model.rotation.y, atan2(tw.x, tw.z), clamp(delta * 6.0, 0.0, 1.0))
			moving = true
		elif not _path.is_empty():
			_target = _path[0]
			_path.remove_at(0)
		elif _wait <= 0.0:
			_wait = randf_range(2.0, 6.0)
			if Townsfolk.here:
				_path = Townsfolk.here.way(position, Townsfolk.here.somewhere(_home, 0.0, 9.0))
				_wait += _path.size() * 1.5 + 3.0
			else:
				var to_there := Tidy.stroll(self, _home, 6.0) - global_position
				_target = position + to_there
	if not wander and _stood.distance_squared_to(position) > 0.1:
		Tidy.person(self)
		_stood = position
	if not moving:
		# The head does for a glance; the body comes round when that is not enough, or to talk
		var by := global_basis.inverse() * to         # what they stand on may itself be turned
		var off := angle_difference(model.rotation.y, atan2(by.x, by.z) if d < 7.0 else _base_yaw)
		if absf(off) > (0.75 if d < 7.0 and not model.talking else 0.2):
			_turning = true
		elif absf(off) < 0.04:
			_turning = false
		if _turning:
			model.rotation.y += clampf(off * 5.0, -3.4, 3.4) * minf(delta, 0.1)
	var listening := is_instance_valid(speaker) and speaker != model and speaker.global_position.distance_to(global_position) < 8.0
	var who := speaker if listening else _player.get("model") as Node3D
	model.watching = who if d < 8.0 else null
	model.speed = _pace if moving else 0.0
	if _name_label:
		_name_label.visible = tags and d < 9.0 and speaker == null
	if _marker:
		var m: String = marker_check.call() if marker_check.is_valid() else ""
		_marker.text = m if speaker == null else ""
		_marker.modulate = Color(1.0, 0.85, 0.2) if m == "!" else Color(0.4, 0.9, 1.0)
		_marker.position.y = _mark_y + sin(Time.get_ticks_msec() * 0.004) * 0.08

## Moves them, and the place they think of as theirs.
func shift(by: Vector3) -> void:
	position += by
	_home += by
	_target += by
