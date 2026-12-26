class_name EpisodeWorld
extends Node3D
## What all thirteen worlds do alike: who is here, the menus and keys, resting at the ship, places that set something off when Jax
## walks into them, and leaving for another world. Each world's own script builds the land and tells its story on top of this.

const QuestData := preload("res://scripts/quests.gd")

var player: Player
var pip: Pip
var hud: HUD
var dialogue: DialogueUI
var menus: GameMenus
var sun: DirectionalLight3D
var ship_root: Node3D
var npcs := {}
var markers := {}
var triggers: Array = []        # [centre, radius, callable]
var trigger_height := 8.0       # how far above or below its centre one still counts
var flown_first := false        # the first trip along a new road from here is flown by hand
var checkpoint := Vector3.ZERO
var checkpoint_yaw := 0.0
var checkpoint_key := "checkpoint"      # what the save calls it: every world keeps its own
var _marker_t := 0.0
var _save_t := 0.0
var _ui_cooldown := 0.0
var _launching := false

func _exit_tree() -> void:
	Terrain.reset_world()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and menus and not menus.is_open() and not _busy():
		menus.open("pause")

func _unhandled_input(event: InputEvent) -> void:
	if _busy() or menus.is_open():
		return
	if event.is_action_pressed("pause"):
		menus.open("pause")
	elif event.is_action_pressed("journal"):
		menus.open("journal")
	elif event.is_action_pressed("map"):
		menus.open("map")
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## True while something is going on that no menu may cover.
func _busy() -> bool:
	return dialogue.active or _launching

# ================================================================== talking
func _talk(lines: Array, on_done := Callable()) -> void:
	player.velocity = Vector3(0, player.velocity.y, 0)
	dialogue.start(lines, on_done)

func _choice(options: Array) -> Dictionary:
	return {"choices": options}

## What somebody wears; who they are is up to Cast.
func _style(top: Color, top2: Color, pants: Color, extra := {}) -> Dictionary:
	var d := {"top": top, "top2": top2, "pants": pants}
	d.merge(extra, true)
	return d

func _korr_style() -> Dictionary:
	return {"scale": 1.2}

func _move_npc(id: String, p: Vector3, yaw_deg: float) -> void:
	var n: NPC = npcs[id]
	n.position = p
	n._home = p
	n._target = p
	n._base_yaw = deg_to_rad(yaw_deg)
	n.model.rotation.y = n._base_yaw

# ================================================================== places
func _marker(id: String, pos: Vector3) -> Node3D:
	var m := Node3D.new()
	add_child(m)
	m.global_position = pos
	markers[id] = m
	return m

func _check_triggers() -> void:
	var p := player.global_position
	for t in triggers:
		var c: Vector3 = t[0]
		if Vector2(p.x - c.x, p.z - c.z).length() < t[1] and absf(p.y - c.y) < trigger_height:
			t[2].call()

func _on_datapad(p: Pickup) -> void:
	var pad: Array = QuestData.DATAPADS.get(p.uid, ["Datapad", ""])
	Game.notify.emit("Record found: %s  (J to read)" % pad[0], Color(0.4, 0.9, 1.0))
	Game.add_xp(20)

func _sides_done() -> int:
	var n := 0
	for q in QuestData.SIDE_QUESTS:
		if Game.is_quest_done(q):
			n += 1
	return n

# ================================================================== the Tuppence
## Where Jax stands after resting at the ship, and so comes back to.
func _rest_point() -> Vector3:
	return ship_root.global_position + Vector3(0, 0.5, -11.0)

func _on_ship_rest() -> void:
	Game.heal(Game.max_health)
	Game.thorns = Game.max_thorns
	Game.stats_changed.emit()
	_set_checkpoint(_rest_point(), PI)
	Game.player_position = player.global_position
	Game.has_position = true
	if Game.save_game():
		Game.notify.emit("Game saved. Health and thorns restored.", Color(0.5, 1.0, 0.6))
	Sfx.play("pickup", -2.0, 0.7)

func _set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = pos
	checkpoint_yaw = yaw
	Game.flags[checkpoint_key] = [pos.x, pos.y, pos.z, yaw]

## The first thing that happens here. Whoever has just flown in sees the landing; a saved game goes on from where it was.
func _open(flag: String, title: String) -> void:
	var first := not Game.flags.has(flag)
	if ShipScene.wanted and not Game.has_position:
		await ShipScene.land(self, first)
	if first:
		call("_intro")
	elif title != "":
		hud.show_area(title)

## In the land beyond the pass, which says its own name: no title of the old one belongs there.
func _beyond() -> bool:
	return Frontier.inside(player.global_position.x, player.global_position.z)

## The camera takes a boss in from top to toe, the first time only.
func _present(foe: Node3D) -> void:
	var key := "seen_" + String(foe.get("display_name"))
	if BossReveal.wanted and not Game.flags.has(key):
		Game.flags[key] = true
		hud.hide_area()
		await BossReveal.play(self, foe)

## Jax goes down, and Pip is with him before it gets dark.
func _down() -> void:
	player.controls_enabled = false
	player.go_down()
	if pip:
		pip.worry()
	await get_tree().create_timer(1.2).timeout
	await hud.fade_to(1.0, 0.6).finished

## Shows a boss and wakes it.
func _meet(foe: Node3D) -> void:
	await _present(foe)
	if not foe.get("active"):
		foe.call("activate")

## Something new for Jax, which he shows off before anything else happens.
func _got(what: String, color: Color, held := true) -> void:
	await NewGear.show_off(self, what, color, held)
	Game.notify.emit(what, color)

## Off the pad and into the next flight.
func _fly_off(wing: Node3D = null) -> void:
	await ShipScene.leave(self, wing)
	Sfx.start_ambience("")
	get_tree().change_scene_to_file("res://scenes/flight.tscn")

## Leaves for another world. The scene and the place in the save share a name, except Verdance, whose scene is the jungle.
func _travel(world: String) -> void:
	_launching = true
	player.controls_enabled = false
	Game.location = world
	Game.has_position = false
	Game.save_game()
	await ShipScene.leave(self, null, true)
	Sfx.start_ambience("")
	if flown_first and SpaceFlight.divert(get_tree(), world):
		return
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % ("jungle" if world == "verdance" else world))
