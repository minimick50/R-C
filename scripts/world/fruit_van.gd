class_name FruitVan
extends Node3D
## The first fight of the game has somebody in it. Bo's fruit van has been stopped on the road to Mossgate, Krell's robots are going through the
## melons, and the driver is down behind the dashboard. See the robots off and Nettie climbs out, says thank you, pays, and says where to spend it.

const SEAT := Vector3(0.0, 0.28, 0.62)
const DOOR := Vector3(-1.95, 0.0, 0.95)       # where they get down, beside the cab

var _world: Node3D
var _robots: Array = []
var _van: Node3D
var _driver: Humanoid
var _nettie: NPC
var _t := 0.0
var _state := "held"                          # held, shouted, clear, out
var _far := false

## robots: those that have to go before the driver comes out.
static func make(world: Node3D, at: Vector3, yaw: float, robots: Array) -> FruitVan:
	var v := FruitVan.new()
	v._world = world
	v._robots = robots
	world.add_child(v)
	v.position = at
	v.rotation.y = deg_to_rad(yaw)
	v._build()
	v.add_to_group("keep_clear")
	return v

func _build() -> void:
	_van = Models.place(self, "dress/fruit_van", Vector3(0, 0.12, 0))
	var body := StaticBody3D.new()
	add_child(body)
	Build.collider_box(body, Vector3(2.35, 1.5, 5.2), Vector3(0, 0.8, 0))
	Build.collider_box(body, Vector3(2.3, 1.7, 2.7), Vector3(0, 2.2, -1.2))
	Build.collider_box(body, Vector3(1.7, 1.6, 2.2), Vector3(0, 3.7, -1.15))
	var sign_ := Build.label(_van, "BO'S FRUIT", Vector3(0, 2.78, 1.86), Color(1.0, 0.95, 0.8), 60, false)
	sign_.outline_modulate = Color(0.5, 0.16, 0.1)
	Build.light(_van, Vector3(0, 0.1, 0), Color(0.5, 0.9, 1.0), 0.8, 4.0)
	_driver = Humanoid.new()
	_van.add_child(_driver)
	_driver.build(Cast.style("Nettie", {}))
	_driver.position = SEAT
	_driver.pose = "kneel"
	# What has come out of the back so far
	for q in [["dress/melon_crate", -2.5, -2.3, 24.0, 0.0], ["dress/melon_crate", -1.6, 3.9, 60.0, 84.0],
		["dress/melon", -3.7, 1.9, 40.0, 0.0], ["dress/melon", -2.7, 4.6, 120.0, 0.0],
			["dress/melon_split", -2.6, 3.2, 200.0, 0.0], ["dress/melon", -4.6, -1.0, 10.0, 0.0],
			["dress/melon_split", -4.0, -2.4, 80.0, 0.0], ["dress/melon", 0.3, 4.4, 75.0, 0.0]]:
		var p: Vector3 = global_transform * Vector3(q[1], 0, q[2])
		p.y = Terrain.height_at(p.x, p.z) + (0.4 if q[4] != 0.0 else 0.0)
		var thing := Models.place(self, q[0], to_local(p), q[3], 1.0)
		thing.rotation.z = deg_to_rad(q[4])
		if q[0] == "dress/melon_crate":
			var solid := StaticBody3D.new()
			thing.add_child(solid)
			Build.collider_box(solid, Vector3(1.24, 0.62, 0.9), Vector3(0, 0.31, 0))

func _process(delta: float) -> void:
	_t += delta
	_van.position.y = 0.12 + sin(_t * 1.7) * 0.035
	_van.rotation.z = sin(_t * 1.1) * 0.006
	if _state == "out":
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	# Up for a look, and straight down again
	var up := smoothstep(0.55, 0.8, sin(_t * 1.6)) if _state != "clear" else 1.0
	_driver.position.y = lerpf(_driver.position.y, SEAT.y + up * 0.42, clampf(delta * 9.0, 0.0, 1.0))
	_driver.rotation.y = sin(_t * 0.9) * 0.7
	_robots = _robots.filter(func(r): return is_instance_valid(r) and not r._dead)
	if _state == "held" and player.global_position.distance_to(global_position) < 27.0:
		_state = "shouted"
		if not _robots.is_empty():
			Game.say("Nettie", "Not the melons! Get your claws off! Oh, somebody, anybody - not the MELONS!")
	if _robots.is_empty() and _state != "clear":
		_state = "clear"
		get_tree().create_timer(1.1, false).timeout.connect(_climb_out)

func _climb_out() -> void:
	_state = "out"
	var ground: Vector3 = global_transform * DOOR
	ground.y = Terrain.height_at(ground.x, ground.z)
	_driver.pose = ""
	_driver.grounded = false
	var from := _driver.global_position
	var t := create_tween()
	t.tween_method(func(k: float): _driver.global_position = from.lerp(ground, k) + Vector3.UP * sin(k * PI) * 1.1, 0.0, 1.0, 0.6)
	t.tween_callback(func():
		_driver.queue_free()
		_nettie = NPC.create(_world, "nettie", "Nettie", "Drives for Bo", ground, rad_to_deg(global_rotation.y) - 90.0, {}, _talk)
		_nettie.marker_check = func(): return "" if Game.flags.has("van_saved") else "!"
		_nettie.model.cheer()
		_nettie.interact_point.add_to_group("fruit_van")
		Sfx.play("ui_confirm", 0.0)
		Game.say("Nettie", "They're gone? They're GONE! Oi! You with the jacket! Come here a second!"))

func _talk() -> void:
	if Game.flags.has("van_saved"):
		_world._talk([["Nettie", ["Dez, at the trading post. Tell Dez that Nettie sent you. It won't make a difference, but tell Dez.",
			"I'll be along as soon as I've picked up the ones that rolled.",
			"Eleven years I've driven this road. Nobody has ever once robbed me of the parsnips."].pick_random()]])
		return
	_world._talk([
		["Nettie", "Four of them! Four, for one van of melons! They said the road was 'pending assessment'. Then one of them sat on my lunch."],
		["Jax", "Krell security. They do that. You all right?"],
		["Nettie", "I am now. Nettie. I drive for Bo, the fruit stall in Mossgate. Here - that's my float for the day, and you've earned it more than Bo has."],
		["Pip", "Forty-five credits. That is thirty-one more than we were paid for the last job."],
		["Nettie", "Then don't sit on it. Dez at the trading post will wind that blaster up a notch for forty. You'll want it: those four were the small ones."],
	], func():
		Game.flags["van_saved"] = true
		Game.add_credits(45)
		Game.add_xp(25)
		Sfx.play("pickup")
		_nettie.model.cheer()
		Game.notify.emit("Nettie gives you 45 credits", Color(1.0, 0.85, 0.4))
		Game.save_game())
