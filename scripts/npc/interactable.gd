class_name Interactable
extends Node3D
## Anything the player can use with the interact key. The world supplies the action and an optional condition.

var prompt := "Interact"
var radius := 2.6
var action: Callable
var condition: Callable

static func create(parent: Node, pos: Vector3, p_prompt: String, p_action: Callable, p_radius := 2.6, p_condition := Callable()) -> Interactable:
	var i := Interactable.new()
	i.prompt = p_prompt
	i.action = p_action
	i.radius = p_radius
	i.condition = p_condition
	i.position = pos
	parent.add_child(i)
	return i

func _ready() -> void:
	add_to_group("interactable")

func can_interact() -> bool:
	return not condition.is_valid() or condition.call()

func interact() -> void:
	if action.is_valid():
		action.call()
