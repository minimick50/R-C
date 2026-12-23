extends Skyland
## Seren: the Choir. Islands in the east where the Makers kept their music. Four crystals stand round a stage; the Cantor sings a
## line on them, and whoever can play it back is given a bridge made of light.

const STAGE := Vector2(126, 134)
const ISLES := [Vector2(170, 100), Vector2(180, 146), Vector2(148, 182)]
const BOWER := Vector2(92, 180)
const TINT := [Color(0.35, 0.95, 0.85), Color(1.0, 0.8, 0.35), Color(1.0, 0.5, 0.65), Color(0.7, 0.55, 1.0)]
const PITCH := [0.75, 0.94, 1.12, 1.5]
const SONGS := [[0, 2, 1], [3, 1, 2, 0], [1, 3, 0, 2, 3]]

var chimes: Array = []           # [gem, light, place]
var bridges: Array = []          # [parts, StaticBody3D, up]
var voices: Array = []           # [gem, awake, place, light]
var boss: Enemy
var _song := 0
var _step := 0
var _playing := false
var _listening := false
var _t := 0.0
var _hum := 3.0
var _bells: Array = []

func here_now(at_: Vector3) -> bool:
	var q := Vector2(at_.x, at_.z)
	if q.distance_to(STAGE) < 23.0 or q.distance_to(BOWER) < 13.0:
		return true
	return ISLES.any(func(i): return q.distance_to(i) < 9.0)

func build() -> void:
	title = "The Choir"
	news = "There is singing somewhere in the east. The Yard has anchors that lead towards it."
	_stage()
	_isles()
	_bower()
	_people()
	_foes()

func _stage() -> void:
	var c := at(STAGE.x, STAGE.y)
	Build.cyl(self, 4.6, 0.5, Build.mat(Color(0.93, 0.91, 0.87), 0.4, 0.0, 0.0, "masonry"), c + Vector3.UP * 0.15, Vector3.ZERO, 4.3, 40)
	Build.torus(self, 4.0, 4.2, Build.glow(Color(0.6, 1.0, 0.9), 1.8), c + Vector3.UP * 0.42)
	var sb := StaticBody3D.new()
	add_child(sb)
	Build.collider_cyl(sb, 4.4, 0.5, c + Vector3.UP * 0.15)
	marker("choir_stage", c + Vector3.UP * 3.0)
	for i in 4:
		var a := deg_to_rad(-62.0 + i * 41.0)
		var q := at(STAGE.x + sin(a) * 12.5, STAGE.y + cos(a) * 12.5)
		var n := prop("outlands/chime", q, rad_to_deg(a) + 180.0, 1.0, Vector3(1.8, 3.0, 1.8))
		var gem := n.find_child("gem", true, false) as MeshInstance3D
		gem.material_override = Build.glow(TINT[i], 0.9)
		var light := Build.light(self, q + Vector3.UP * 4.0, TINT[i], 0.8, 9.0)
		var idx := i
		Knock.make(self, q + Vector3.UP * 3.2, 1.3, func(): _struck(idx), {"once": false})
		chimes.append([gem, light, q])
	for q in [[-9, -13, 20.0], [9, -14, 340.0], [-15, -4, 70.0]]:
		prop("makers/arch", at(STAGE.x + q[0], STAGE.y + q[1]), q[2], 0.8)
	for k in 4:
		var a := deg_to_rad(120.0 + k * 40.0)
		prop("makers/lamp", at(STAGE.x + sin(a) * 15.5, STAGE.y + cos(a) * 15.5), rad_to_deg(a), 1.0)
	prop("props/prop_bench", at(STAGE.x - 5.5, STAGE.y - 7.5), 30.0)
	prop("props/prop_bench", at(STAGE.x + 5.5, STAGE.y - 7.5), -30.0)
	datapad("pad_sky_choir", at(STAGE.x - 12, STAGE.y - 10))

## A bridge of light from the stage's island to another, made of tiles that arrive one after the other.
func _light_bridge(to: Vector2, r: float, tint: Color) -> Array:
	var dir := (to - STAGE).normalized()
	var a2 := STAGE + dir * 17.2
	var b2 := to - dir * (r - 3.0)
	var a := at(a2.x, a2.y, 0.04)
	var b := at(b2.x, b2.y, 0.04)
	var n := int(a.distance_to(b) / 1.15)
	var tiles := []
	var face := Basis.looking_at(b - a, Vector3.UP)
	for i in n:
		var t := (i + 0.5) / n
		var m := Build.box(self, Vector3(2.9, 0.14, 0.98), Build.glow(Color(tint.r, tint.g, tint.b, 0.62), 1.5), Vector3.ZERO)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.global_transform = Transform3D(face, a.lerp(b, t) + Vector3.UP * sin(t * PI) * 1.1)
		tiles.append(m)
	var body := StaticBody3D.new()
	add_child(body)
	for i in 8:
		var p0 := a.lerp(b, i / 8.0) + Vector3.UP * sin(i / 8.0 * PI) * 1.1
		var p1 := a.lerp(b, (i + 1) / 8.0) + Vector3.UP * sin((i + 1) / 8.0 * PI) * 1.1
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(3.0, 0.3, p0.distance_to(p1) + 0.1)
		cs.shape = bx
		body.add_child(cs)
		cs.global_transform = Transform3D(Basis.looking_at(p1 - p0, Vector3.UP), (p0 + p1) * 0.5 - Vector3.UP * 0.1)
	var out := [tiles, body, false]
	_set_bridge(out, false)
	return out

func _set_bridge(b: Array, on: bool) -> void:
	b[2] = on
	for m in b[0]:
		(m as Node3D).visible = on
	for cs in (b[1] as StaticBody3D).get_children():
		(cs as CollisionShape3D).set_deferred("disabled", not on)

func _raise(i: int) -> void:
	_set_bridge(bridges[i], true)
	var k := 0
	for m in bridges[i][0]:
		var n := m as Node3D
		var full := n.scale
		n.scale = Vector3.ONE * 0.01
		var t := create_tween()
		t.tween_interval(k * 0.07)
		t.tween_property(n, "scale", full, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if k % 4 == 0:
			var note := 0.75 + k * 0.05
			var spot := n.global_position
			t.parallel().tween_callback(func(): Sfx.play_at("crystal", spot, -4.0, note))
		k += 1

func _isles() -> void:
	for i in ISLES.size():
		bridges.append(_light_bridge(ISLES[i], 8.0, TINT[i]))
		var c := at(ISLES[i].x, ISLES[i].y)
		var out: Vector2 = (ISLES[i] - STAGE).normalized() * 2.4
		var q := at(ISLES[i].x + out.x, ISLES[i].y + out.y)
		var yaw := look(q, at(STAGE.x, STAGE.y))
		prop("makers/petal", q - Vector3.UP * 0.2, yaw, 0.9)
		var n := prop("outlands/chime", q, yaw, 0.72, Vector3(1.3, 2.2, 1.3))
		var gem := n.find_child("gem", true, false) as MeshInstance3D
		gem.material_override = Build.mat(Color(0.35, 0.38, 0.42), 0.25, 0.1)
		var light := Build.light(self, q + Vector3.UP * 3.0, TINT[i], 0.0, 14.0)
		voices.append([gem, false, q, light])
		var idx := i
		Interactable.create(self, q + Vector3.UP * 1.0, "Wake the voice", func(): _wake(idx), 3.0, func(): return not voices[idx][1] and bridges[idx][2])
		treasure(c + Vector3(-out.y, 0, out.x) * 1.8, "credits", 40, "sky_choir_%d" % i)
		for k in 5:
			var a := k * TAU / 5.0 + i
			Foliage.single(self, ["flower", "fern", "grass_mint"][k % 3], at(ISLES[i].x + cos(a) * 5.2, ISLES[i].y + sin(a) * 5.2, -0.1),
				_rng.randf_range(0.8, 1.5), a)
	marker("voice", voices[0][2] + Vector3.UP * 4.0)

func _bower() -> void:
	bridges.append(_light_bridge(BOWER, 12.0, Color(0.85, 1.0, 0.9)))
	var c := at(BOWER.x, BOWER.y)
	Garden.lumen_tree(self, c + Vector3(0, -0.3, 0), 1.9, _rng)
	var sb := StaticBody3D.new()
	add_child(sb)
	Build.collider_cyl(sb, 1.0, 8.0, c + Vector3.UP * 4.0)
	marker("bower", c + Vector3.UP * 4.0)
	# Glass bells in its branches, dark until the song is finished
	for k in 14:
		var a := k * 2.4
		var r := 2.2 + (k % 4) * 0.9
		var y := 6.2 + (k % 5) * 0.8
		var q := c + Vector3(cos(a) * r, y, sin(a) * r)
		Build.cyl(self, 0.02, 1.4, Build.mat(Color(0.85, 0.72, 0.4), 0.3, 0.8), q + Vector3.UP * 0.9, Vector3.ZERO, -1.0, 5)
		var bell := Build.cyl(self, 0.42, 0.6, Build.mat(Color(0.5, 0.56, 0.6), 0.2, 0.2), q, Vector3.ZERO, 0.14, 12)
		_bells.append([bell, TINT[k % 4]])
	treasure(at(BOWER.x - 7, BOWER.y + 5), "credits", 120, "sky_bower")

func _people() -> void:
	var c := at(STAGE.x, STAGE.y)
	var can := person("cantor", "Cantor Oriole", "Keeper of the songs", c + Vector3(0, 0.4, 0), 180.0,
		w._keeper_style(Color(0.75, 0.55, 0.95), 1.1), _talk_cantor)
	can.marker_check = func():
		if Game.quest_stage("first_song") <= 0 and not Game.is_quest_done("first_song"): return "!"
		return "?" if Game.at_stage("first_song", 4) or Game.at_stage("loose_notes",
			1) else ("!" if Game.is_quest_done("first_song") and not Game.quests.has("loose_notes") else "")
	Interactable.create(self, c + Vector3(0, 1.2, -4.0), "Hear the line again", func(): _sing(), 3.0,
		func(): return Game.at_stage("first_song", 1) and not _playing)
	marker("song_note", Garden.point(-138, 142, 1.2))
	if Game.quests.has("loose_notes"):
		_scatter()

## The loose notes are only there to be found once somebody has missed them.
func _scatter() -> void:
	var spots := [Garden.point(-138, 142, 1.2), Garden.point(-34, 134, 1.2), Garden.point(8, 157, 1.2), Garden.point(-160, 40, 1.2),
		Garden.point(72, 44, 1.2), at(STAGE.x + 15, STAGE.y - 9, 1.2), at(ISLES[1].x - 3, ISLES[1].y + 4, 1.4)]
	for i in spots.size():
		var l := Pickup.place(self, spots[i], "song_note", 1, "sky_note_%d" % i)
		if l:
			l.add_to_group("song_note")
			l.collected.connect(func(_q): Game.add_quest_counter("loose_notes"))

func _foes() -> void:
	for q in [["trooper", STAGE.x - 8, STAGE.y - 8], ["trooper", STAGE.x + 7, STAGE.y - 10], ["hornet", STAGE.x, STAGE.y - 13],
			["aegis", STAGE.x - 12, STAGE.y + 2], ["hornet", ISLES[0].x, ISLES[0].y], ["hornet", ISLES[1].x, ISLES[1].y],
			["hornet", ISLES[2].x, ISLES[2].y]]:
		foe(q[0], at(q[1], q[2]))
	Pickup.place(self, at(STAGE.x - 14, STAGE.y + 8, 0.7), "health", 25)
	Pickup.place(self, at(BOWER.x + 6, BOWER.y - 6, 0.7), "health", 25)

# ------------------------------------------------------------------ the music
func _ring(i: int, loud := 0.0) -> void:
	var gem := chimes[i][0] as MeshInstance3D
	var light := chimes[i][1] as OmniLight3D
	Sfx.play_at("crystal", chimes[i][2] + Vector3.UP * 3.0, 3.0 + loud, PITCH[i])
	FX.ring(chimes[i][2] + Vector3.UP * 0.3, TINT[i], 3.4, 0.45)
	gem.material_override = Build.glow(TINT[i], 5.0)
	light.light_energy = 5.0
	var t := create_tween()
	t.tween_property(light, "light_energy", 0.8, 0.5)
	t.tween_callback(func(): gem.material_override = Build.glow(TINT[i], 0.9))

## The Cantor plays the line, one crystal after another.
func _sing() -> void:
	if _playing or _song >= SONGS.size():
		return
	_playing = true
	_listening = false
	_step = 0
	var t := create_tween()
	t.tween_interval(0.7)
	for k in SONGS[_song]:
		var i: int = k
		t.tween_callback(func(): _ring(i))
		t.tween_interval(0.72)
	t.tween_callback(func():
		_playing = false
		_listening = true
		Game.notify.emit("Your turn: play it back on the crystals.", Color(0.7, 1.0, 0.9)))

func _struck(i: int) -> void:
	if _playing:
		return
	_ring(i)
	if not _listening or not Game.at_stage("first_song", 1):
		return
	if SONGS[_song][_step] == i:
		_step += 1
		if _step >= SONGS[_song].size():
			_listening = false
			_right()
	else:
		_listening = false
		_step = 0
		Sfx.play("wpn_dry", 0.0, 0.7)
		Game.notify.emit("Not quite. Listen again.", Color(1.0, 0.75, 0.6))
		var t := create_tween()
		t.tween_interval(1.0)
		t.tween_callback(_sing)

func _right() -> void:
	var i := _song
	_song += 1
	Game.flags["choir_song"] = _song
	Sfx.sting("item")
	FX.ring(at(STAGE.x, STAGE.y, 0.6), Color(0.7, 1.0, 0.9), 12.0, 0.8)
	_raise(i)
	Game.add_quest_counter("first_song")
	if Game.at_stage("first_song", 1):
		if i == 0:
			Game.say("Pip", "It made a BRIDGE! You played a bridge! Do another one!")
		var t := create_tween()
		t.tween_interval(3.2)
		t.tween_callback(_sing)
	else:
		Game.say("Pip", "Three bridges! And there's something asleep on the end of every one.")

func _show_voice(i: int) -> void:
	voices[i][1] = true
	(voices[i][0] as MeshInstance3D).material_override = Build.glow(TINT[i], 3.4)
	(voices[i][3] as OmniLight3D).light_energy = 2.6

func _wake(i: int) -> void:
	if voices[i][1]:
		return
	Game.flags["voice_%d" % i] = true
	_show_voice(i)
	Sfx.play_at("crystal", voices[i][2], 4.0, PITCH[i] * 0.5)
	FX.flash(voices[i][2] + Vector3.UP * 2.0, TINT[i], 3.0, 0.4)
	if Game.at_stage("first_song", 2):
		Game.add_quest_counter("first_song")
		if Game.at_stage("first_song", 3):
			_raise(3)
			Game.say("Pip", "They're all singing at once! Listen, Jax, that's a CHORD. And there's a fourth bridge. And somebody on the end of it with their fingers in their ears.")
			_send_boss()

func tick(delta: float) -> void:
	_t += delta
	# The voices that are awake hum to themselves, in turn
	_hum -= delta
	if _hum < 0.0:
		_hum = randf_range(1.4, 2.6)
		var up := range(3).filter(func(k): return voices[k][1])
		if not up.is_empty() and not _playing and here_now(w.player.global_position):
			var k: int = up[randi() % up.size()]
			Sfx.play_at("crystal", voices[k][2], -7.0, PITCH[k] * [0.5, 1.0, 0.75][randi() % 3])

func _bloom() -> void:
	for b in _bells:
		(b[0] as MeshInstance3D).material_override = Build.glow(b[1], 2.6)
	Build.light(self, at(BOWER.x, BOWER.y, 7.0), Color(0.85, 1.0, 0.9), 4.0, 30.0)

# ------------------------------------------------------------------ the story
func restore() -> void:
	when_near(at(STAGE.x, STAGE.y), 19.0, _arrive)
	var stage := Game.quest_stage("first_song")
	var done := Game.is_quest_done("first_song")
	_song = int(Game.flags.get("choir_song", 0)) if stage < 2 and not done else 3
	for i in 3:
		if i < _song:
			_set_bridge(bridges[i], true)
		if Game.flags.has("voice_%d" % i) or stage >= 3 or done:
			_show_voice(i)
	if stage >= 3 or done:
		_set_bridge(bridges[3], true)
	if stage >= 4 or done:
		_bloom()
	if Game.at_stage("first_song", 3):
		_send_boss.call_deferred()

func _arrive() -> void:
	if not Game.flags.has("choir_in"):
		Game.flags["choir_in"] = true
		Game.start_quest("first_song")
		Game.say("Pip", "It's a stage! With giant crystals! Jax, if you hit one, I bet it... no, wait, ask first. ALWAYS ask first.")
	if w.checkpoint.distance_to(at(STAGE.x, STAGE.y)) > 40.0:
		w._set_checkpoint(at(STAGE.x - 4, STAGE.y - 9, 0.5), PI)

func _send_boss() -> void:
	if is_instance_valid(boss):
		return
	boss = foe("bulwark", at(BOWER.x + 3, BOWER.y - 6), true, "THE CRITIC")
	boss.aggro_range = 22.0
	boss.max_hp *= 1.5
	boss.hp = boss.max_hp
	boss.defeated.connect(func(_e):
		if Game.at_stage("first_song", 3):
			Game.advance_quest("first_song")
			_bloom()
			Sfx.sting("victory")
			Game.say("Pip", "He said it was 'derivative'. Everybody's a critic. Well. Not any more he isn't. Oh, LOOK at the tree!"))

func _talk_cantor() -> void:
	if not Game.quests.has("first_song"):
		Game.start_quest("first_song")
	if Game.at_stage("loose_notes", 1):
		say([["Cantor Oriole",
			["Seven notes. Each one in the right place, and one of them slightly flat. That one was always flat. I'm so glad you didn't mend it.",
			"The song has a middle again. Thank you. It was very odd, going straight from the beginning to the end."]]],
			func(): Game.advance_quest("loose_notes"))
	elif Game.at_stage("first_song", 0):
		say([["Cantor Oriole", ["Hush. No, forgive me. Don't hush. It has been far too quiet here for far too long.",
			"The Makers did not build bridges between these isles. They SANG them. I have the songs. But I have no hands for the crystals, you see. Only sleeves."]],
			["Jax", "I've got hands."],
			["Cantor Oriole", ["You have! Two! Then listen: I shall sing a line, and the crystals will light. Strike them in the same order. A wrench will do. The Makers used a small silver hammer, but they were rather precious about it.", "Three lines, three bridges. At the end of each there's a voice asleep. Wake all three, and we may hear the First Song through."]]], func():
				Game.advance_quest("first_song")
				for k in _song:
					Game.add_quest_counter("first_song")
				_sing())
	elif Game.at_stage("first_song", 1):
		say([["Cantor Oriole", "Listen, then strike. There's no hurry. The song's been waiting nine thousand years; it can manage another minute."]], func():
			if not _playing:
				_sing())
	elif Game.at_stage("first_song", 2):
		say([["Cantor Oriole", "Cross the bridges and wake the voices. They're heavy sleepers. They're crystals."]])
	elif Game.at_stage("first_song", 3):
		say([["Cantor Oriole", "There's a person on the Bower who does not care for music. He has a hammer, and it isn't a small silver one."]])
	elif Game.at_stage("first_song", 4):
		say([["Cantor Oriole", ["Do you hear it? That is the First Song. It was sung when this garden was a handful of stones. Nobody living had heard it, until just now. You and I, and a small robot.", "I'm not able to cry. If I were, I should be making a dreadful mess of the stage. Here. With all my heart."]]], func(): Game.advance_quest("first_song"))
	elif not Game.quests.has("loose_notes"):
		say([["Cantor Oriole", "There's one more thing. When the Krell came, some notes were shaken loose. Seven of them, all over the garden. You'd know them. They hang in the air and look as if they've forgotten something."]], func():
			Game.start_quest("loose_notes")
			_scatter())
	else:
		say([["Cantor Oriole", "I am teaching Bramble to sing. It's going very badly. We're having a wonderful time."]])

func point_markers() -> void:
	var best := INF
	for v in voices:
		var d: float = (v[2] as Vector3).distance_to(w.player.global_position)
		if not v[1] and d < best:
			best = d
			w.markers["voice"].global_position = v[2] + Vector3.UP * 4.0
	_nearest("song_note", 0.6)
	if is_instance_valid(boss):
		w.markers["critic"] = boss
