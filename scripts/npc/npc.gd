class_name NPC
extends Node3D
## A townsperson or story character. Faces the player when nearby and shows a quest marker above the head.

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
var _marker: Label3D
var _name_label: Label3D
var _mark_y := 2.75
var _player: Node3D
var marker_check: Callable   # returns "!" "?" or ""

## Folk from other worlds: [features, skin]
const KIN := {
	"vexa": ["horns", Color(0.62, 0.3, 0.42)], "neeko": ["frill", Color(0.3, 0.62, 0.55)], "pell": ["ears", Color(0.55, 0.62, 0.8)],
	"dex": ["frill", Color(0.55, 0.42, 0.7)],
	"bo": ["horns", Color(0.75, 0.45, 0.3)], "kasimir": ["horns", Color(0.45, 0.5, 0.62)], "olek": ["frill", Color(0.42, 0.6, 0.36)],
	"mags": ["ears", Color(0.7, 0.5, 0.72)],
	"aster": ["ears", null], "quill": ["ears", null], "lio": ["ears", null],
}
const SKINS := [Color(0.36, 0.62, 0.6), Color(0.6, 0.45, 0.74), Color(0.48, 0.64, 0.4), Color(0.78, 0.46, 0.36), Color(0.45, 0.55, 0.78)]

## Women whose hair alone would not say so.
const WOMEN := ["Mrs Hoopla", "Nana Vega", "Neeko", "Mags", "Tove Lindqvist", "Zara Okafor", "Wren", "Rook Hallam", "Zephyrine", "Bice"]

static func _kindred(id: String, p_name: String, style: Dictionary) -> Dictionary:
	if style.has("kin") or style.get("hero", false):
		return style
	var out := style.duplicate()
	if p_name in WOMEN:
		out["lady"] = true
	if KIN.has(id):
		out["kin"] = KIN[id][0]
		if KIN[id][1] != null:
			out["skin"] = KIN[id][1]
	elif p_name == "":
		var h := absi(hash(str(style.get("top")) + str(style.get("skin")) + str(style.get("hair"))))
		if h % 100 < 55:
			out["kin"] = ["horns", "ears", "frill"][h % 3]
			out["skin"] = SKINS[(h / 7) % SKINS.size()]
			if out["kin"] == "frill":
				out["hair"] = (out["skin"] as Color).darkened(0.45)
	return out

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
	n.model.build(_kindred(id, p_name, style))
	n.model.rotation.y = n._base_yaw
	var body := StaticBody3D.new()
	n.add_child(body)
	Build.collider_cyl(body, 0.35, 1.8, Vector3(0, 0.9, 0))
	if p_name != "":
		n._name_label = Build.label(n, p_name if p_title == "" else "%s\n%s" % [p_name, p_title], Vector3(0, 2.25, 0), Color(1, 1, 1), 36)
		n._name_label.visible = false
		n._marker = Build.label(n, "", Vector3(0, 2.75, 0), Color(1.0, 0.85, 0.2), 110)
		n.interact_point = Interactable.create(n, Vector3(0, 1.0, 0), "Talk to " + p_name, on_talk, 3.0)
	var tall: float = 2.12 * float(style.get("scale", 1.0))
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
			position += tw.normalized() * 1.4 * delta
			position.y = lerpf(position.y, Townsfolk.here.floor_at(position),
				clampf(delta * 12.0, 0.0, 1.0)) if Townsfolk.here else Terrain.height_at(position.x, position.z)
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
				_target = _home + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	if not moving:
		var face := _base_yaw
		if d < 7.0:
			face = atan2(to.x, to.z)
		model.rotation.y = lerp_angle(model.rotation.y, face, clamp(delta * 4.0, 0.0, 1.0))
	model.speed = 1.4 if moving else 0.0
	if _name_label:
		_name_label.visible = d < 9.0
	if _marker:
		var m: String = marker_check.call() if marker_check.is_valid() else ""
		_marker.text = m
		_marker.modulate = Color(1.0, 0.85, 0.2) if m == "!" else Color(0.4, 0.9, 1.0)
		_marker.position.y = _mark_y + sin(Time.get_ticks_msec() * 0.004) * 0.08
