extends Node
## Procedurally generated sound effects and ambience, so the project needs no audio files.

const RATE := 22050
const DIR := "res://assets/sfx/"
const VOICES := 28
const VOICES_3D := 28

## The game's older sound names, each now played with recorded clips: [clip, extra dB]
const ALIAS := {
	"blaster": ["wpn_blaster", 0.0], "phaser": ["wpn_phaser_start", 0.0], "crossbow": ["wpn_crossbow", 0.0], "wrench": ["wpn_wrench_swing", 0.0],
	"hit": ["imp_robot", 0.0], "clang": ["wpn_wrench_hit", 0.0], "explode": ["exp_medium", 2.0], "hurt": ["jax_hurt_thud", 0.0],
	"jump": ["jax_jump_spring", -4.0], "boost": ["jax_double_jump", -2.0], "pickup": ["pick_item", 0.0], "coin": ["pick_coin", -2.0],
	"ui": ["ui_click", -2.0], "shield": ["imp_shield", 0.0], "crystal": ["crystal_ring", -2.0], "engine": ["mach_door_hydraulic", 0.0],
}

## Recorded sounds laid under the synthesised ambience of each world: kind -> [[clip, dB], ...]
const BEDS := {
	"jungle": [["amb_jungle_insects", -16.0], ["amb_birds", -13.0]], "haven": [["amb_birds", -12.0], ["amb_river", -26.0]], "city": [["amb_city", -14.0], ["amb_wind", -20.0]],
	"ice": [["amb_wind_cold", -10.0]], "desert": [["amb_wind", -14.0]], "forge": [["lava_loop", -16.0], ["amb_quake_rumble", -18.0]],
	"tide": [["amb_wind", -20.0], ["amb_birds", -18.0]], "foundry": [["amb_machine_room", -16.0], ["amb_wind", -20.0]], "meridian": [["amb_night_insects", -16.0], ["amb_wind", -20.0]],
	"seren": [["amb_birds", -15.0], ["amb_wind", -18.0]], "vesper": [["amb_rain", -10.0], ["amb_wind_cold", -12.0]], "vesper_clear": [["amb_wind", -18.0], ["amb_birds", -16.0]],
}

var sounds := {}
var players: Array[AudioStreamPlayer] = []
var players_3d: Array[AudioStreamPlayer3D] = []
var ambience: AudioStreamPlayer
var music: AudioStreamPlayer
var _index := {}
var _clips := {}
var _last_variant := {}
var _last_time := {}
var _started := {}            # player -> when it began, so that the oldest voice gives way
var _loops := {}              # key -> AudioStreamPlayer
var _beds: Array[AudioStreamPlayer] = []
var _t := 0.0
var _coin_n := 0
var _coin_t := -10.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	_index = JSON.parse_string(FileAccess.get_file_as_string(DIR + "index.json"))
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		players.append(p)
	for i in VOICES_3D:
		var q := AudioStreamPlayer3D.new()
		q.bus = "SFX"
		q.unit_size = 9.0
		q.max_distance = 75.0
		q.attenuation_filter_cutoff_hz = 9000.0
		q.panning_strength = 0.8
		add_child(q)
		players_3d.append(q)
	_build()
	ambience = AudioStreamPlayer.new()
	ambience.volume_db = -20.0
	ambience.bus = "Ambience"
	add_child(ambience)
	music = AudioStreamPlayer.new()
	music.volume_db = -18.0
	music.bus = "Music"
	add_child(music)

func _make_buses() -> void:
	for n in ["SFX", "Music", "Ambience"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var room := AudioEffectReverb.new()
	room.room_size = 0.35
	room.damping = 0.6
	room.wet = 0.07
	room.dry = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), room)
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, lim)

func _process(delta: float) -> void:
	_t += delta / maxf(Engine.time_scale, 0.05)

func has(id: String) -> bool:
	return _index.has(id) or sounds.has(id) or ALIAS.has(id)

## Picks a clip (never the same variant twice running). Returns [stream, dB] or an empty array.
func _pick(id: String) -> Array:
	var gain := 0.0
	if ALIAS.has(id):
		gain = ALIAS[id][1]
		id = ALIAS[id][0]
	if _index.has(id):
		var n := int(_index[id]["n"])
		var k := randi_range(1, n)
		if n > 1 and k == _last_variant.get(id, 0):
			k = k % n + 1
		_last_variant[id] = k
		var path := "%s%s_%d.ogg" % [DIR, id, k]
		if not _clips.has(path):
			_clips[path] = load(path)
		return [_clips[path], gain + float(_index[id]["gain"])]
	if sounds.has(id):
		return [sounds[id], gain]
	return []

## Many copies of one sound in the same instant only add noise, so near-identical starts are dropped.
func _too_soon(id: String) -> bool:
	if _t - _last_time.get(id, -10.0) < 0.03:
		return true
	_last_time[id] = _t
	return false

func _voice(pool: Array) -> Node:
	var oldest: Node = pool[0]
	for p in pool:
		if not p.playing:
			_started[p] = _t
			return p
		if _started.get(p, 0.0) < _started.get(oldest, 0.0):
			oldest = p
	_started[oldest] = _t
	return oldest

func play(id: String, volume_db := 0.0, pitch := 1.0) -> void:
	if _too_soon(id):
		return
	var c := _pick(id)
	if c.is_empty():
		return
	var p := _voice(players) as AudioStreamPlayer
	p.stream = c[0]
	p.volume_db = volume_db + float(c[1])
	p.pitch_scale = clampf(pow(pitch, 0.7) * randf_range(0.95, 1.05), 0.3, 3.0)
	p.play()

func play_at(id: String, pos: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		play(id, volume_db, pitch)
		return
	if cam.global_position.distance_to(pos) > 75.0 or _too_soon(id + "@"):
		return
	var c := _pick(id)
	if c.is_empty():
		return
	var p := _voice(players_3d) as AudioStreamPlayer3D
	p.stream = c[0]
	p.global_position = pos
	p.volume_db = volume_db + float(c[1]) + 3.0
	p.pitch_scale = clampf(pow(pitch, 0.7) * randf_range(0.94, 1.06), 0.3, 3.0)
	p.play()

## A held sound such as a beam or a glide. Call it every frame with on = true; it fades in and out by itself.
func loop(key: String, id: String, on: bool, volume_db := -6.0, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = _loops.get(key)
	if p == null:
		if not on:
			return
		var c := _pick(id)
		if c.is_empty():
			return
		p = AudioStreamPlayer.new()
		p.stream = c[0]
		p.bus = "SFX"
		p.set_meta("gain", float(c[1]))
		p.volume_db = -60.0
		add_child(p)
		p.play()
		_loops[key] = p
	p.pitch_scale = clampf(pitch, 0.3, 3.0)
	var want: float = volume_db + float(p.get_meta("gain")) if on else -70.0
	p.volume_db = move_toward(p.volume_db, want, 6.0 if on else 3.5)
	if not on and p.volume_db <= -60.0:
		p.queue_free()
		_loops.erase(key)

func stop_loops() -> void:
	for k in _loops:
		_loops[k].queue_free()
	_loops.clear()

## Coins climb a scale while they keep coming.
func coin() -> void:
	_coin_n = _coin_n + 1 if _t - _coin_t < 0.7 else 0
	_coin_t = _t
	var steps := [0, 2, 4, 5, 7, 9, 11, 12, 14, 16]
	var c := _pick("coin")
	if c.is_empty():
		return
	var p := _voice(players) as AudioStreamPlayer
	p.stream = c[0]
	p.volume_db = -6.0 + float(c[1])
	p.pitch_scale = pow(2.0, float(steps[mini(_coin_n, steps.size() - 1)]) / 12.0) * 0.9
	p.play()

func _set_bed(kind: String) -> void:
	for b in _beds:
		b.queue_free()
	_beds.clear()
	for e in BEDS.get(kind, []):
		var c := _pick(e[0])
		if c.is_empty():
			continue
		var p := AudioStreamPlayer.new()
		p.stream = c[0]
		p.bus = "Ambience"
		p.volume_db = float(e[1]) + float(c[1])
		add_child(p)
		p.play()
		_beds.append(p)

func start_ambience(kind: String) -> void:
	_set_bed(kind)
	stop_loops()
	if kind == "jungle":
		ambience.stream = sounds["amb_jungle"]
		ambience.play()
		music.stream = sounds["music_explore"]
		music.play()
	elif kind == "city":
		ambience.stream = _lazy("amb_city")
		ambience.play()
		music.stream = _lazy("music_city")
		music.play()
	elif kind == "ice":
		ambience.stream = _lazy("amb_ice")
		ambience.play()
		music.stream = _lazy("music_ice")
		music.play()
	elif kind == "desert":
		ambience.stream = _lazy("amb_desert")
		ambience.play()
		music.stream = _lazy("music_desert")
		music.play()
	elif kind == "forge":
		ambience.stream = _lazy("amb_forge")
		ambience.play()
		music.stream = _lazy("music_forge")
		music.play()
	elif kind == "tide":
		ambience.stream = _lazy("amb_tide")
		ambience.play()
		music.stream = _lazy("music_tide")
		music.play()
	elif kind == "foundry":
		ambience.stream = _lazy("amb_foundry")
		ambience.play()
		music.stream = _lazy("music_foundry")
		music.play()
	elif kind == "meridian":
		ambience.stream = _lazy("amb_meridian")
		ambience.play()
		music.stream = _lazy("music_meridian")
		music.play()
	elif kind == "seren":
		ambience.stream = _lazy("amb_seren")
		ambience.play()
		music.stream = _lazy("music_seren")
		music.play()
	elif kind == "haven":
		ambience.stream = sounds["amb_jungle"]
		ambience.play()
		music.stream = _lazy("music_haven")
		music.play()
	elif kind == "vesper":
		ambience.stream = _lazy("amb_vesper")
		ambience.play()
		music.stream = _lazy("music_vesper")
		music.play()
	elif kind == "vesper_clear":
		ambience.stream = _lazy("amb_seren")
		ambience.play()
		music.stream = _lazy("music_home")
		music.play()
	elif kind == "space":
		ambience.stream = sounds["amb_space"]
		ambience.play()
		music.stream = sounds["music_explore"]
		music.play()
	else:
		ambience.stop()
		music.stop()

## Swaps the music track without touching the ambience: "explore", "city", "ice", "desert", "battle" or "".
func set_music(kind: String) -> void:
	var id: String = {"explore": "music_explore", "city": "music_city", "ice": "music_ice", "desert": "music_desert", "forge": "music_forge", "tide": "music_tide", "finale": "music_finale", "foundry": "music_foundry", "titan": "music_titan", "meridian": "music_meridian", "executor": "music_executor", "seren": "music_seren", "liquidator": "music_liquidator", "haven": "music_haven", "receiver": "music_receiver", "home": "music_home", "vesper": "music_vesper", "thunderhead": "music_thunderhead", "battle": "music_battle"}.get(kind, "")
	if id == "":
		music.stop()
		return
	var stream := _lazy(id)
	if music.stream != stream or not music.playing:
		music.stream = stream
		music.play()

## Long loops that only some levels need are made the first time they are asked for.
func _lazy(id: String) -> AudioStreamWAV:
	if not sounds.has(id):
		match id:
			"amb_city": sounds[id] = _loop(8.0, _city_sample)
			"music_city": sounds[id] = _loop(16.0, _city_music_sample)
			"music_battle": sounds[id] = _loop(8.0, _battle_sample)
			"amb_ice": sounds[id] = _loop(8.0, _ice_sample)
			"music_ice": sounds[id] = _loop(16.0, _ice_music_sample)
			"amb_desert": sounds[id] = _loop(8.0, _desert_sample)
			"music_desert": sounds[id] = _loop(16.0, _desert_music_sample)
			"amb_forge": sounds[id] = _loop(8.0, _forge_sample)
			"music_forge": sounds[id] = _loop(16.0, _forge_music_sample)
			"amb_tide": sounds[id] = _loop(8.0, _tide_sample)
			"music_tide": sounds[id] = _loop(16.0, _tide_music_sample)
			"music_finale": sounds[id] = _loop(16.0, _finale_sample)
			"amb_foundry": sounds[id] = _loop(8.0, _foundry_sample)
			"music_foundry": sounds[id] = _loop(16.0, _foundry_music_sample)
			"music_titan": sounds[id] = _loop(16.0, _titan_sample)
			"amb_meridian": sounds[id] = _loop(8.0, _meridian_sample)
			"music_meridian": sounds[id] = _loop(16.0, _meridian_music_sample)
			"music_executor": sounds[id] = _loop(16.0, _executor_sample)
			"amb_seren": sounds[id] = _loop(8.0, _seren_sample)
			"music_seren": sounds[id] = _loop(16.0, _seren_music_sample)
			"music_liquidator": sounds[id] = _loop(16.0, _liquidator_sample)
			"music_haven": sounds[id] = _loop(16.0, _haven_music_sample)
			"music_receiver": sounds[id] = _loop(16.0, _receiver_sample)
			"music_home": sounds[id] = _loop(24.0, _home_sample)
			"amb_vesper": sounds[id] = _loop(8.0, _vesper_sample)
			"music_vesper": sounds[id] = _loop(16.0, _vesper_music_sample)
			"music_thunderhead": sounds[id] = _loop(16.0, _thunderhead_sample)
	return sounds[id]

var _wind := 0.0
var _wind2 := 0.0
func _city_sample(t: float, _i: int) -> float:
	# High-altitude wind with slow gusts, a distant traffic hum and the odd wind chime
	_wind = lerp(_wind, randf() * 2.0 - 1.0, 0.02)
	_wind2 = lerp(_wind2, _wind, 0.05)
	var gust := 0.5 + 0.5 * sin(TAU * t / 8.0) * sin(TAU * t / 4.0 + 1.0)
	var s := _wind2 * (0.9 + gust * 1.4)
	s += sin(TAU * 98.0 * t + sin(TAU * 0.5 * t) * 2.0) * 0.025
	for c in [[1.3, 1568.0], [1.45, 2093.0], [4.8, 1760.0], [6.2, 2349.0], [6.35, 1568.0]]:
		var dt: float = t - c[0]
		if dt > 0.0 and dt < 1.4:
			s += sin(TAU * c[1] * dt) * exp(-dt * 3.5) * 0.05
	return s

func _city_music_sample(t: float, _i: int) -> float:
	# Warm, airy progression with a slow plucked melody
	var chords := [[146.83, 185.0, 220.0, 277.18], [123.47, 164.81, 196.0, 246.94], [130.81, 164.81, 196.0, 246.94], [110.0, 146.83, 185.0, 220.0]]
	var idx := int(t / 4.0) % 4
	var local := fmod(t, 4.0)
	var ch: Array = chords[idx]
	var s := 0.0
	for f in ch:
		s += sin(TAU * f * t + sin(TAU * 0.3 * t) * 0.4) * 0.075
	s *= min(1.0, local * 1.5) * min(1.0, (4.0 - local) * 1.5)
	var step := int(local / 0.5)
	var note: float = ch[(step * 3) % 4] * 2.0
	var nt := fmod(local, 0.5)
	if step % 4 != 3:
		s += (sin(TAU * note * t) + 0.25 * sin(TAU * note * 3.0 * t)) * exp(-nt * 7.0) * 0.07
	return s

var _ice_w := 0.0
var _ice_w2 := 0.0
func _ice_sample(t: float, _i: int) -> float:
	# Hollow polar wind: filtered noise with a whistling resonance and slow gusts
	_ice_w = lerp(_ice_w, randf() * 2.0 - 1.0, 0.04)
	_ice_w2 = lerp(_ice_w2, _ice_w, 0.08)
	var gust := 0.45 + 0.55 * pow(0.5 + 0.5 * sin(TAU * t / 8.0 + sin(TAU * t / 2.0) * 0.6), 2.0)
	var s := _ice_w2 * (0.7 + gust * 1.6)
	s += sin(TAU * (620.0 + 80.0 * sin(TAU * t / 8.0)) * t) * 0.012 * gust
	s += sin(TAU * 73.4 * t) * 0.02
	return s

func _ice_music_sample(t: float, _i: int) -> float:
	# Sparse, glassy pads with a bell-like motif
	var chords := [[130.81, 196.0, 246.94, 311.13], [116.54, 174.61, 233.08, 293.66], [103.83, 155.56, 207.65, 261.63], [116.54, 155.56, 196.0, 293.66]]
	var idx := int(t / 4.0) % 4
	var local := fmod(t, 4.0)
	var ch: Array = chords[idx]
	var s := 0.0
	for f in ch:
		s += sin(TAU * f * t + sin(TAU * 0.2 * t) * 0.3) * 0.06
	s *= min(1.0, local * 0.8) * min(1.0, (4.0 - local) * 1.2)
	var step := int(local / 0.75)
	var nt := fmod(local, 0.75)
	if step < 5 and (step + idx) % 3 != 2:
		var note: float = ch[(step * 2 + idx) % 4] * 4.0
		s += (sin(TAU * note * t) + 0.4 * sin(TAU * note * 2.76 * t)) * exp(-nt * 5.0) * 0.05
	return s

var _sand_w := 0.0
var _sand_w2 := 0.0
func _desert_sample(t: float, _i: int) -> float:
	# Warm, dry wind with sand hiss on the gusts, and a hawk crying far overhead
	_sand_w = lerp(_sand_w, randf() * 2.0 - 1.0, 0.03)
	_sand_w2 = lerp(_sand_w2, _sand_w, 0.06)
	var gust := 0.4 + 0.6 * pow(0.5 + 0.5 * sin(TAU * t / 8.0 + 0.8), 2.0)
	var s := _sand_w2 * (0.6 + gust * 1.2)
	s += (randf() * 2.0 - 1.0) * 0.015 * gust
	for c in [[2.0, 1.0], [5.3, 0.8]]:
		var dt: float = t - c[0]
		if dt > 0.0 and dt < 0.9:
			var f: float = 2600.0 - dt * 1300.0
			s += sin(TAU * f * dt) * sin(PI * dt / 0.9) * 0.05 * c[1]
	return s

func _desert_music_sample(t: float, _i: int) -> float:
	# A low drone and a plucked, oud-like melody in a Phrygian-dominant scale over a hand drum
	var root := 110.0
	var s := sin(TAU * root * t) * 0.07 + sin(TAU * root * 1.5 * t) * 0.04 + sin(TAU * root * 0.5 * t) * 0.05
	var scale := [1.0, 1.0667, 1.25, 1.3333, 1.5, 1.6, 1.7778, 2.0]
	var phrase := [0, 1, 2, 1, 0, 4, 3, 2, 1, 2, 4, 5, 4, 2, 1, 0, 4, 5, 6, 7, 6, 4, 5, 4, 2, 1, 2, 3, 2, 1, 0, 0]
	var step := int(t / 0.5) % phrase.size()
	var nt := fmod(t, 0.5)
	var f: float = root * 2.0 * scale[phrase[step]]
	var pl := sin(TAU * f * t) + 0.45 * sin(TAU * f * 2.0 * t) + 0.2 * sin(TAU * f * 3.0 * t)
	s += pl * exp(-nt * 6.0) * 0.07
	# Hand drum: doum on 1 and 3-and, tek on the off-beats
	var bt := fmod(t, 2.0)
	for d in [[0.0, 70.0, 0.25], [1.25, 70.0, 0.18], [0.5, 380.0, 0.08], [1.5, 380.0, 0.08], [1.75, 380.0, 0.06]]:
		var dt: float = bt - d[0]
		if dt > 0.0 and dt < 0.25:
			if d[1] < 100.0:
				s += sin(TAU * d[1] * dt * (1.0 - dt)) * exp(-dt * 14.0) * d[2]
			else:
				s += (randf() * 2.0 - 1.0) * exp(-dt * 40.0) * d[2]
	return s

var _rumble := 0.0
var _rumble2 := 0.0

func _forge_sample(t: float, _i: int) -> float:
	# A deep volcanic rumble, crackling embers and the odd lava bubble popping
	_rumble = lerp(_rumble, randf() * 2.0 - 1.0, 0.004)
	_rumble2 = lerp(_rumble2, _rumble, 0.01)
	var swell := 0.6 + 0.4 * sin(TAU * t / 8.0)
	var s := _rumble2 * 3.0 * swell
	if randf() < 0.0009:
		s += (randf() * 2.0 - 1.0) * 0.25
	s += (randf() * 2.0 - 1.0) * 0.006
	for b in [[1.3, 90.0], [3.9, 70.0], [6.2, 110.0]]:
		var dt: float = t - b[0]
		if dt > 0.0 and dt < 0.3:
			var f: float = b[1] * (1.0 + dt * 4.0)
			s += sin(TAU * f * dt) * exp(-dt * 12.0) * 0.18
	return s

func _forge_music_sample(t: float, _i: int) -> float:
	# Heavy anvil percussion, a low brass-like riff and a bright hopeful counter-melody, 120 bpm
	var beat := 0.5
	var root := 73.42
	var bar := int(t / 2.0) % 8
	var roots := [1.0, 1.0, 1.189, 1.335, 1.0, 1.0, 1.498, 1.335]
	var f: float = root * roots[bar]
	var bt := fmod(t, 2.0)
	var riff := (sin(TAU * f * t) + 0.5 * sin(TAU * f * 2.0 * t) + 0.3 * sin(TAU * f * 3.0 * t)) * (0.5 + 0.5 * exp(-fmod(t, beat) * 3.0))
	var s := riff * 0.06
	var mel := [0, 2, 4, 7, 4, 2, 4, 9, 7, 4, 2, 0, 2, 4, 2, -1]
	var st := int(t / 1.0) % mel.size()
	var mf: float = root * 4.0 * pow(2.0, mel[st] / 12.0)
	var nt := fmod(t, 1.0)
	s += (sin(TAU * mf * t) + 0.3 * sin(TAU * mf * 2.0 * t)) * exp(-nt * 2.5) * 0.04
	# Anvil hits on 1 and 3, a kick on every beat
	for a in [0.0, 1.0]:
		var dt: float = bt - a
		if dt > 0.0 and dt < 0.4:
			s += (sin(TAU * 1250.0 * dt) + sin(TAU * 1870.0 * dt) * 0.6) * exp(-dt * 18.0) * 0.06
	var kt := fmod(t, beat)
	if kt < 0.2:
		s += sin(TAU * 55.0 * kt * (1.0 - kt * 2.0)) * exp(-kt * 16.0) * 0.22
	return s

var _surf := 0.0
var _surf2 := 0.0

func _tide_sample(t: float, _i: int) -> float:
	# Waves rolling over shallows in slow swells, a light breeze and the odd glassy shimmer from the reef
	_surf = lerp(_surf, randf() * 2.0 - 1.0, 0.08)
	_surf2 = lerp(_surf2, _surf, 0.05)
	var swell := pow(0.5 + 0.5 * sin(TAU * t / 4.0 - 1.2), 3.0)
	var s := (_surf - _surf2) * 1.6 * (0.15 + swell) + _surf2 * 0.4 * swell
	for c in [[1.1, 1568.0], [3.4, 2093.0], [5.7, 1760.0], [6.3, 2637.0]]:
		var dt: float = t - c[0]
		if dt > 0.0 and dt < 1.2:
			s += sin(TAU * c[1] * dt) * exp(-dt * 4.0) * 0.025
	return s

func _tide_music_sample(t: float, _i: int) -> float:
	# Warm open pads, a rippling Lydian arpeggio and soft bells, 90 bpm
	var root := 98.0
	var bar := int(t / 4.0) % 4
	var roots := [1.0, 1.122, 1.335, 1.189]
	var f: float = root * roots[bar]
	var bt := fmod(t, 4.0)
	var pad_env := minf(1.0, bt * 1.5) * (1.0 - smoothstep(3.6, 4.0, bt) * 0.4)
	var s := (sin(TAU * f * t) + sin(TAU * f * 1.5 * t) * 0.6 + sin(TAU * f * 2.0 * t) * 0.4 + sin(TAU * f * 2.52 * t) * 0.25) * 0.035 * pad_env
	var arp := [0, 4, 7, 11, 14, 11, 7, 4]
	var step := 0.3333
	var ai := int(t / step) % arp.size()
	var at := fmod(t, step)
	var af: float = f * 2.0 * pow(2.0, (arp[ai] + 6 * int(arp[ai] == 7)) / 12.0)
	s += (sin(TAU * af * t) + 0.25 * sin(TAU * af * 3.0 * t)) * exp(-at * 7.0) * 0.035
	var mel := [7, 9, 11, 14, 11, 9, 7, 4]
	var mi := int(t / 2.0) % mel.size()
	var mt := fmod(t, 2.0)
	var mf: float = root * 8.0 * pow(2.0, mel[mi] / 12.0)
	s += (sin(TAU * mf * t) + 0.4 * sin(TAU * mf * 2.76 * t)) * exp(-mt * 2.2) * 0.022
	return s

func _finale_sample(t: float, _i: int) -> float:
	# The final fight: a fast pulsing bass, choir-like stacked fifths and big drums, 150 bpm
	var beat := 0.4
	var root := 55.0
	var bar := int(t / 1.6) % 10
	var roots := [1.0, 1.0, 1.189, 1.189, 0.891, 0.891, 1.335, 1.26, 1.0, 1.0]
	var f: float = root * roots[bar]
	var et := fmod(t, beat * 0.5)
	var bass := (sin(TAU * f * t) + 0.6 * sin(TAU * f * 2.0 * t) + 0.3 * sin(TAU * f * 3.0 * t)) * exp(-et * 6.0)
	var s := bass * 0.08
	var vib := sin(TAU * 5.0 * t) * 0.004
	var choir := 0.0
	for k in [4.0, 6.0, 8.0]:
		choir += sin(TAU * f * k * t * (1.0 + vib)) + 0.3 * sin(TAU * f * k * 2.0 * t * (1.0 + vib))
	s += choir * 0.012 * (0.7 + 0.3 * sin(TAU * t / 1.6))
	var kt := fmod(t, beat)
	if kt < 0.25:
		s += sin(TAU * 52.0 * kt * (1.0 - kt * 2.0)) * exp(-kt * 14.0) * 0.26
	var st := fmod(t + beat, beat * 2.0)
	if st < 0.15:
		s += (randf() * 2.0 - 1.0) * exp(-st * 22.0) * 0.12
	var ht := fmod(t, beat * 0.25)
	s += (randf() * 2.0 - 1.0) * exp(-ht * 90.0) * 0.02
	return s

var _hum := 0.0

func _foundry_sample(t: float, _i: int) -> float:
	# A deep machine hum under everything, slow distant hammer strokes and a warm dusty wind
	_hum = lerp(_hum, randf() * 2.0 - 1.0, 0.03)
	var s := (sin(TAU * 41.0 * t) * 0.5 + sin(TAU * 61.5 * t) * 0.25) * 0.06 * (0.8 + 0.2 * sin(TAU * t / 8.0))
	s += _hum * 0.18
	for c in [[0.6, 92.0], [2.6, 87.0], [4.6, 92.0], [6.1, 78.0]]:
		var dt: float = t - c[0]
		if dt > 0.0 and dt < 1.5:
			s += (sin(TAU * c[1] * dt) + 0.5 * sin(TAU * c[1] * 2.71 * dt)) * exp(-dt * 3.0) * 0.07
	return s

func _foundry_music_sample(t: float, _i: int) -> float:
	# Dorian brass-like pads, a plucked ostinato like a struck anvil, 100 bpm
	var root := 73.4
	var bar := int(t / 4.0) % 4
	var roots := [1.0, 1.0, 1.335, 1.122]
	var f: float = root * roots[bar]
	var bt := fmod(t, 4.0)
	var pad_env := minf(1.0, bt * 2.0) * (1.0 - smoothstep(3.5, 4.0, bt) * 0.5)
	var s := (sin(TAU * f * 2.0 * t) + 0.5 * sin(TAU * f * 3.0 * t) + 0.35 * sin(TAU * f * 4.0 * t) + 0.2 * sin(TAU * f * 5.0 * t)) * 0.03 * pad_env
	var ost := [0, 7, 10, 12, 7, 10, 3, 5]
	var step := 0.3
	var oi := int(t / step) % ost.size()
	var ot := fmod(t, step)
	var of: float = f * 4.0 * pow(2.0, ost[oi] / 12.0)
	s += (sin(TAU * of * t) + 0.3 * sin(TAU * of * 2.4 * t)) * exp(-ot * 9.0) * 0.04
	var kt := fmod(t, 1.2)
	if kt < 0.3:
		s += sin(TAU * 58.0 * kt * (1.0 - kt)) * exp(-kt * 10.0) * 0.16
	return s

func _titan_sample(t: float, _i: int) -> float:
	# The Forge Titan: heavy half-time drums, a grinding low drone and a minor brass riff, 120 bpm
	var beat := 0.5
	var root := 49.0
	var bar := int(t / 2.0) % 8
	var roots := [1.0, 1.0, 1.189, 1.122, 1.0, 1.0, 1.335, 1.26]
	var f: float = root * roots[bar]
	var s := (sin(TAU * f * t) + 0.5 * _sq(t, f * 2.0) * 0.4 + 0.3 * sin(TAU * f * 3.01 * t)) * 0.06
	var riff := [0, 3, 7, 3, 10, 7, 3, 2]
	var ri := int(t / 0.25) % riff.size()
	var rt := fmod(t, 0.25)
	var rf: float = f * 4.0 * pow(2.0, riff[ri] / 12.0)
	s += (sin(TAU * rf * t) + 0.5 * sin(TAU * rf * 2.0 * t) + 0.25 * sin(TAU * rf * 3.0 * t)) * exp(-rt * 6.0) * 0.03
	var kt := fmod(t, beat * 2.0)
	if kt < 0.35:
		s += sin(TAU * 46.0 * kt * (1.0 - kt * 1.5)) * exp(-kt * 9.0) * 0.3
	var st := fmod(t + beat, beat * 2.0)
	if st < 0.2:
		s += (randf() * 2.0 - 1.0) * exp(-st * 18.0) * 0.14
	return s

func _meridian_sample(t: float, _i: int) -> float:
	# A soft endless wind across the twilight, far-off wind chimes and crickets in the dusk grass
	_hum = lerp(_hum, randf() * 2.0 - 1.0, 0.02)
	var s := _hum * 0.16 * (0.75 + 0.25 * sin(TAU * t / 8.0))
	for c in [[0.7, 1568.0], [2.2, 1975.5], [3.1, 1318.5], [5.0, 2349.3], [6.4, 1760.0]]:
		var dt: float = t - c[0]
		if dt > 0.0 and dt < 2.0:
			s += (sin(TAU * c[1] * dt) + 0.4 * sin(TAU * c[1] * 2.76 * dt)) * exp(-dt * 2.2) * 0.025
	var ct := fmod(t, 0.9)
	if ct < 0.12:
		s += sin(TAU * 4400.0 * t) * (0.5 + 0.5 * sin(TAU * 60.0 * t)) * exp(-ct * 30.0) * 0.012
	return s

func _meridian_music_sample(t: float, _i: int) -> float:
	# A slow walking song: open fifths, a plucked pentatonic melody and a soft hand drum, 84 bpm
	var root := 82.4
	var bar := int(t / 4.0) % 4
	var roots := [1.0, 1.189, 0.891, 1.0]
	var f: float = root * roots[bar]
	var bt := fmod(t, 4.0)
	var pad_env := minf(1.0, bt * 1.5) * (1.0 - smoothstep(3.6, 4.0, bt) * 0.4)
	var s := (sin(TAU * f * 2.0 * t) + 0.6 * sin(TAU * f * 3.0 * t) + 0.25 * sin(TAU * f * 4.0 * t)) * 0.028 * pad_env
	var mel := [0, 2, 4, 7, 9, 7, 4, 2, 0, 4, 7, 12, 9, 7, 4, 2]
	var step := 0.5
	var mi := int(t / step) % mel.size()
	var mt := fmod(t, step)
	var mf: float = f * 4.0 * pow(2.0, mel[mi] / 12.0)
	s += (sin(TAU * mf * t) + 0.35 * sin(TAU * mf * 2.0 * t)) * exp(-mt * 5.0) * 0.035
	var kt := fmod(t, 0.714)
	if kt < 0.25:
		s += sin(TAU * 110.0 * kt * (1.0 - kt)) * exp(-kt * 12.0) * 0.12
	return s

func _executor_sample(t: float, _i: int) -> float:
	# The Executor: a cold, precise march, square-wave bass, ticking hats and a brass alarm motif, 128 bpm
	var beat := 60.0 / 128.0
	var root := 55.0
	var bar := int(t / (beat * 4.0)) % 4
	var roots := [1.0, 1.0, 1.189, 0.944]
	var f: float = root * roots[bar]
	var bi := int(t / (beat * 0.5)) % 8
	var bass_on := bi in [0, 2, 3, 5, 6]
	var bt := fmod(t, beat * 0.5)
	var s := _sq(t, f) * (0.07 * exp(-bt * 4.0) if bass_on else 0.0)
	var motif := [12, 0, 15, 0, 14, 0, 10, 7]
	var mi := int(t / (beat * 2.0)) % motif.size()
	if motif[mi] != 0:
		var mt := fmod(t, beat * 2.0)
		var mf: float = f * 4.0 * pow(2.0, (motif[mi] - 12) / 12.0)
		s += (sin(TAU * mf * t) + 0.5 * sin(TAU * mf * 2.0 * t) + 0.3 * sin(TAU * mf * 3.0 * t)) * exp(-mt * 2.5) * 0.03
	var kt := fmod(t, beat)
	if kt < 0.3:
		s += sin(TAU * 52.0 * kt * (1.0 - kt * 1.5)) * exp(-kt * 10.0) * 0.26
	var ht := fmod(t, beat * 0.25)
	if ht < 0.05:
		s += (randf() * 2.0 - 1.0) * exp(-ht * 60.0) * 0.05
	return s

func _seren_sample(t: float, _i: int) -> float:
	# High wind over the cloud sea, falling water far below and glassy bell tones from the bloom spires
	_hum = lerp(_hum, randf() * 2.0 - 1.0, 0.015)
	var s := _hum * 0.14 * (0.7 + 0.3 * sin(TAU * t / 8.0))
	s += (randf() * 2.0 - 1.0) * 0.012
	for c in [[0.4, 1046.5], [1.9, 1396.9], [3.3, 1174.7], [4.6, 1568.0], [6.2, 1318.5]]:
		var dt: float = t - c[0]
		if dt > 0.0 and dt < 2.5:
			s += (sin(TAU * c[1] * dt) + 0.3 * sin(TAU * c[1] * 3.01 * dt)) * exp(-dt * 1.6) * 0.022
	return s

func _seren_music_sample(t: float, _i: int) -> float:
	# A bright, airy theme: lydian pads, a music-box melody and a light pulse, 96 bpm
	var beat := 60.0 / 96.0
	var root := 98.0
	var bar := int(t / (beat * 4.0)) % 4
	var roots := [1.0, 1.122, 0.891, 1.0]
	var f: float = root * roots[bar]
	var bt := fmod(t, beat * 4.0)
	var pad_env := minf(1.0, bt * 1.2)
	var s := (sin(TAU * f * 2.0 * t) + 0.5 * sin(TAU * f * 3.0 * t) + 0.4 * sin(TAU * f * 2.0 * 1.414 * t)) * 0.024 * pad_env
	var mel := [0, 4, 6, 7, 11, 7, 6, 4, 2, 6, 9, 14, 11, 9, 7, 6]
	var step := beat * 0.5
	var mi := int(t / step) % mel.size()
	var mt := fmod(t, step)
	var mf: float = f * 4.0 * pow(2.0, mel[mi] / 12.0)
	s += (sin(TAU * mf * t) + 0.25 * sin(TAU * mf * 3.0 * t)) * exp(-mt * 6.0) * 0.032
	var kt := fmod(t, beat)
	if kt < 0.2:
		s += sin(TAU * 70.0 * kt) * exp(-kt * 14.0) * 0.09
	return s

func _liquidator_sample(t: float, _i: int) -> float:
	# The Liquidator: heavy brass stabs over a driving engine bass and a choir pad trying to break through, 132 bpm
	var beat := 60.0 / 132.0
	var root := 49.0
	var bar := int(t / (beat * 4.0)) % 4
	var roots := [1.0, 1.0, 1.26, 1.122]
	var f: float = root * roots[bar]
	var et := fmod(t, beat * 0.5)
	var s := _sq(t, f) * exp(-et * 6.0) * 0.08 + sin(TAU * f * t) * 0.08
	var stab := [1, 0, 0, 1, 0, 0, 1, 0]
	var si := int(t / (beat * 0.5)) % 8
	if stab[si] == 1:
		for k in [2.0, 2.52, 3.0]:
			s += (sin(TAU * f * k * 2.0 * t) + 0.5 * sin(TAU * f * k * 4.0 * t)) * exp(-et * 7.0) * 0.03
	s += (sin(TAU * f * 8.0 * t) + sin(TAU * f * 10.08 * t)) * 0.008 * (0.5 + 0.5 * sin(TAU * t / 4.0))
	var kt := fmod(t, beat)
	if kt < 0.3:
		s += sin(TAU * 48.0 * kt * (1.0 - kt * 1.5)) * exp(-kt * 10.0) * 0.28
	var st := fmod(t + beat, beat * 2.0)
	if st < 0.18:
		s += (randf() * 2.0 - 1.0) * exp(-st * 20.0) * 0.12
	return s

func _haven_music_sample(t: float, _i: int) -> float:
	# Haven: the opening jungle theme come home - warm major chords, a plucked melody and brushed drums, 100 bpm
	var beat := 60.0 / 100.0
	var bar := int(t / (beat * 4.0)) % 4
	var chords := [[196.0, 246.94, 293.66], [261.63, 329.63, 392.0], [220.0, 261.63, 329.63], [293.66, 369.99, 440.0]]
	var ch: Array = chords[bar]
	var bt := fmod(t, beat * 4.0)
	var s := 0.0
	for f in ch:
		s += (sin(TAU * float(f) * t) + 0.3 * sin(TAU * float(f) * 2.0 * t)) * 0.028
	s *= minf(1.0, bt * 2.0)
	var mel := [0, 2, 4, 7, 9, 7, 4, 2, 4, 7, 12, 11, 9, 7, 4, 2]
	var step := beat * 0.5
	var mi := int(t / step) % mel.size()
	var mt := fmod(t, step)
	var mf: float = float(ch[0]) * 2.0 * pow(2.0, mel[mi] / 12.0)
	s += (sin(TAU * mf * t) * 0.7 + _sq(t, mf) * 0.08) * exp(-mt * 7.0) * 0.06
	s += sin(TAU * float(ch[0]) * 0.5 * t) * 0.07 * exp(-fmod(t, beat) * 3.0)
	var kt := fmod(t, beat * 2.0)
	if kt < 0.25:
		s += sin(TAU * 60.0 * kt) * exp(-kt * 12.0) * 0.12
	var ht := fmod(t + beat * 0.5, beat)
	if ht < 0.08:
		s += (randf() * 2.0 - 1.0) * exp(-ht * 40.0) * 0.05
	return s

func _receiver_sample(t: float, _i: int) -> float:
	# The Receiver: cold machine pulses, a ticking clock and a low stamp on every bar, 120 bpm
	var beat := 60.0 / 120.0
	var bar := int(t / (beat * 4.0)) % 4
	var roots := [55.0, 55.0, 51.91, 61.74]
	var f: float = roots[bar]
	var sixteenth := beat * 0.25
	var st := fmod(t, sixteenth)
	var pat := [1, 0, 1, 1, 0, 1, 0, 1, 1, 0, 1, 0, 1, 1, 0, 1]
	var pi_ := int(t / sixteenth) % 16
	var s := sin(TAU * f * t) * 0.12
	if pat[pi_] == 1:
		s += _sq(t, f * 2.0) * exp(-st * 18.0) * 0.07
	var arp := [4.0, 6.0, 4.76, 8.0]
	s += sin(TAU * f * arp[int(t / (beat * 0.5)) % 4] * 2.0 * t) * exp(-fmod(t, beat * 0.5) * 9.0) * 0.04
	var tick := fmod(t, beat * 0.5)
	if tick < 0.02:
		s += sin(TAU * 3200.0 * tick) * (1.0 - tick / 0.02) * 0.06
	var kt := fmod(t, beat)
	if kt < 0.3:
		s += sin(TAU * 46.0 * kt * (1.0 - kt * 1.4)) * exp(-kt * 9.0) * 0.3
	var bt := fmod(t, beat * 4.0)
	if bt < 0.4:
		s += (sin(TAU * 36.0 * bt) + (randf() * 2.0 - 1.0) * 0.5) * exp(-bt * 8.0) * 0.18
	return s

func _home_sample(t: float, _i: int) -> float:
	# The ending: a slow, warm theme - the Haven melody at half speed over long chords and a soft bell, 72 bpm
	var beat := 60.0 / 72.0
	var bar := int(t / (beat * 4.0)) % 6
	var chords := [[196.0, 246.94, 293.66], [164.81, 196.0, 246.94], [130.81, 164.81, 196.0], [146.83, 185.0, 220.0], [196.0, 246.94, 293.66], [146.83, 196.0, 246.94]]
	var ch: Array = chords[bar]
	var bt := fmod(t, beat * 4.0)
	var s := 0.0
	for f in ch:
		s += (sin(TAU * float(f) * t) + 0.4 * sin(TAU * float(f) * 2.0 * t) + 0.15 * sin(TAU * float(f) * 3.0 * t)) * 0.03
	s *= minf(1.0, bt * 0.8) * minf(1.0, (beat * 4.0 - bt) * 3.0)
	var mel := [7, 4, 2, 4, 0, 2, 4, 7]
	var step := beat
	var mi := int(t / step) % mel.size()
	var mt := fmod(t, step)
	var mf: float = 392.0 * pow(2.0, mel[mi] / 12.0)
	s += (sin(TAU * mf * t) + 0.3 * sin(TAU * mf * 2.0 * t)) * exp(-mt * 2.2) * 0.05
	s += sin(TAU * float(ch[0]) * 0.5 * t) * 0.06
	return s

func _battle_sample(t: float, _i: int) -> float:
	# Driving bass ostinato, off-beat stabs and a kick, 140 bpm
	var beat := 60.0 / 140.0
	var bar := int(t / (beat * 4.0)) % 4
	var roots := [110.0, 110.0, 87.31, 98.0]
	var root: float = roots[bar]
	var eighth := beat * 0.5
	var et := fmod(t, eighth)
	var s := _sq(t, root) * exp(-et * 9.0) * 0.12 + sin(TAU * root * 0.5 * t) * 0.1
	var bt := fmod(t, beat)
	s += sin(TAU * (50.0 + 90.0 * exp(-bt * 30.0)) * bt) * exp(-bt * 10.0) * 0.45
	var step := int(t / eighth) % 8
	if step % 2 == 1:
		for f in [root * 2.0, root * 2.0 * 1.189, root * 3.0]:
			s += sin(TAU * f * t) * exp(-et * 14.0) * 0.06
	var sixteenth := beat * 0.25
	var arp := [root * 4.0, root * 4.0 * 1.189, root * 6.0, root * 4.0 * 1.498]
	var an: float = arp[int(t / sixteenth) % 4]
	s += sin(TAU * an * t) * exp(-fmod(t, sixteenth) * 18.0) * 0.035
	return s

# ------------------------------------------------------------------ synthesis
func _build() -> void:
	sounds["blaster"] = _wav(0.16, func(t, i): return _sq(t, lerp(900.0, 300.0, t / 0.16)) * _env(t, 0.005, 0.16) * 0.35)
	sounds["phaser"] = _wav(0.12, func(t, i): return (sin(TAU * 1400.0 * t + sin(TAU * 60.0 * t) * 6.0)) * _env(t, 0.01, 0.12) * 0.25)
	sounds["crossbow"] = _wav(0.22, func(t, i): return (randf() * 2 - 1) * _env(t, 0.002, 0.08) * 0.5 + sin(TAU * 180.0 * t) * _env(t, 0.001, 0.22) * 0.4)
	sounds["wrench"] = _wav(0.2, func(t, i): return (randf() * 2 - 1) * _env(t, 0.01, 0.2) * 0.35 * (1.0 - t * 4.0))
	sounds["hit"] = _wav(0.1, func(t, i): return (_sq(t, 220.0) * 0.4 + (randf() * 2 - 1) * 0.5) * _env(t, 0.001, 0.1) * 0.5)
	sounds["clang"] = _wav(0.35, func(t, i): return (sin(TAU * 523.0 * t) + sin(TAU * 1310.0 * t) * 0.6 + sin(TAU * 2093 * t) * 0.3) * _env(t, 0.001, 0.35) * 0.3)
	sounds["explode"] = _wav(0.9, func(t, i): return (randf() * 2 - 1) * pow(1.0 - t / 0.9, 2.0) * 0.8 * (0.6 + 0.4 * sin(TAU * 40 * t)))
	sounds["hurt"] = _wav(0.25, func(t, i): return _sq(t, lerp(300.0, 120.0, t / 0.25)) * _env(t, 0.005, 0.25) * 0.35)
	sounds["jump"] = _wav(0.18, func(t, i): return sin(TAU * lerp(250.0, 600.0, t / 0.18) * t) * _env(t, 0.01, 0.18) * 0.25)
	sounds["boost"] = _wav(0.3, func(t, i): return (randf() * 2 - 1) * _env(t, 0.02, 0.3) * 0.3)
	sounds["pickup"] = _wav(0.25, func(t, i): return sin(TAU * (880.0 if t < 0.1 else 1320.0) * t) * _env(t, 0.005, 0.25) * 0.3)
	sounds["coin"] = _wav(0.18, func(t, i): return _sq(t, 1600.0 if t < 0.06 else 2100.0) * _env(t, 0.002, 0.18) * 0.15)
	sounds["ui"] = _wav(0.06, func(t, i): return sin(TAU * 1000.0 * t) * _env(t, 0.002, 0.06) * 0.25)
	sounds["talk"] = _wav(0.04, func(t, i): return _sq(t, 520.0) * _env(t, 0.002, 0.04) * 0.08)
	sounds["objective"] = _wav(0.4, func(t, i): return (sin(TAU * 660.0 * t) + sin(TAU * 990.0 * t)) * _env(t, 0.01, 0.4) * 0.2)
	sounds["quest"] = _wav(0.6, func(t, i): return _arp(t, [523.0, 659.0, 784.0], 0.12) * _env(t, 0.01, 0.6) * 0.25)
	sounds["complete"] = _wav(0.9, func(t, i): return _arp(t, [523.0, 659.0, 784.0, 1047.0], 0.13) * _env(t, 0.01, 0.9) * 0.25)
	sounds["levelup"] = _wav(1.0, func(t, i): return _arp(t, [392.0, 523.0, 659.0, 784.0, 1047.0], 0.09) * _env(t, 0.01, 1.0) * 0.25)
	sounds["shield"] = _wav(0.3, func(t, i): return sin(TAU * 300.0 * t + sin(TAU * 25 * t) * 4.0) * _env(t, 0.01, 0.3) * 0.25)
	sounds["crystal"] = _wav(1.2, func(t, i): return (sin(TAU * 880.0 * t) + sin(TAU * 1318.5 * t) * 0.7 + sin(TAU * 1760.0 * t) * 0.4) * _env(t, 0.005, 1.2) * 0.2)
	sounds["alarm"] = _wav(0.8, func(t, i): return _sq(t, 440.0 if fmod(t, 0.2) < 0.1 else 330.0) * _env(t, 0.01, 0.8) * 0.15)
	sounds["engine"] = _wav(2.5, func(t, i): return ((randf() * 2 - 1) * 0.5 + sin(TAU * 55.0 * t) * 0.5) * min(1.0, t * 2.0) * min(1.0, (2.5 - t) * 2.0) * 0.5)
	sounds["amb_jungle"] = _loop(8.0, _jungle_sample)
	sounds["amb_space"] = _loop(6.0, func(t, i): return sin(TAU * 55.0 * t) * 0.15 + sin(TAU * 82.5 * t) * 0.1 + (randf() * 2 - 1) * 0.02)
	sounds["music_explore"] = _loop(16.0, _music_sample)

var _noise_lp := 0.0
func _jungle_sample(t: float, _i: int) -> float:
	_noise_lp = lerp(_noise_lp, randf() * 2.0 - 1.0, 0.04)
	var s := _noise_lp * 0.6
	# Bird calls: short chirps at fixed times within the loop
	for c in [[0.7, 2400.0], [1.1, 2900.0], [3.2, 1800.0], [3.35, 2100.0], [5.6, 3100.0], [6.9, 2600.0], [7.05, 2600.0]]:
		var dt: float = t - c[0]
		if dt > 0.0 and dt < 0.12:
			s += sin(TAU * (c[1] + sin(dt * 90.0) * 300.0) * dt) * sin(PI * dt / 0.12) * 0.25
	# Insects: amplitude-modulated buzz
	s += sin(TAU * 4200.0 * t) * (0.5 + 0.5 * sin(TAU * 13.0 * t)) * 0.03 * (0.5 + 0.5 * sin(TAU * 0.25 * t))
	return s

func _music_sample(t: float, _i: int) -> float:
	# Gentle adventurous pad: 4 chords, 4 seconds each, with a soft arpeggio
	var chords := [[220.0, 277.18, 329.63], [174.61, 220.0, 261.63], [196.0, 246.94, 293.66], [164.81, 207.65, 246.94]]
	var idx := int(t / 4.0) % 4
	var local := fmod(t, 4.0)
	var ch: Array = chords[idx]
	var s := 0.0
	for f in ch:
		s += sin(TAU * f * t) * 0.12 + sin(TAU * f * 2.0 * t) * 0.03
	s *= min(1.0, local * 2.0) * min(1.0, (4.0 - local) * 2.0)
	var step := int(local / 0.25)
	var note: float = ch[step % 3] * (2.0 if step % 8 < 4 else 4.0)
	var nt := fmod(local, 0.25)
	s += sin(TAU * note * t) * exp(-nt * 14.0) * 0.08
	return s

var _rain := 0.0
var _gale := 0.0
func _vesper_sample(t: float, _i: int) -> float:
	# A storm: hard rain, a howling wind that rises and falls, and two long rolls of thunder per loop
	_rain = lerp(_rain, randf() * 2.0 - 1.0, 0.6)
	_gale = lerp(_gale, randf() * 2.0 - 1.0, 0.012)
	var gust := 0.6 + 0.4 * sin(TAU * t / 8.0) * sin(TAU * t / 2.67 + 0.7)
	var s := _rain * 0.05 + _gale * 0.32 * gust
	s += sin(TAU * (180.0 + 40.0 * gust) * t) * _gale * 0.03
	for c in [1.2, 5.4]:
		var dt: float = t - c
		if dt > 0.0 and dt < 2.4:
			s += (randf() * 2.0 - 1.0) * exp(-dt * 1.4) * 0.12 * (0.6 + 0.4 * sin(TAU * 3.0 * dt))
			s += sin(TAU * 38.0 * dt) * exp(-dt * 2.0) * 0.1
	return s

func _vesper_music_sample(t: float, _i: int) -> float:
	# Driving and windswept: a low ostinato in D minor, a soaring lead fifth above, soft toms, 112 bpm
	var beat := 60.0 / 112.0
	var bar := int(t / (beat * 4.0)) % 4
	var roots := [73.42, 65.41, 58.27, 65.41]
	var f: float = roots[bar]
	var eighth := beat * 0.5
	var et := fmod(t, eighth)
	var oct: float = [1.0, 2.0, 1.5, 2.0, 1.0, 2.0, 1.5, 2.4][int(t / eighth) % 8]
	var s := sin(TAU * f * oct * t) * exp(-et * 6.0) * 0.1
	s += sin(TAU * f * t) * 0.07
	var bt := fmod(t, beat * 4.0)
	var lead: float = [4.0, 4.5, 3.0, 4.0][bar] * f * 2.0
	s += (sin(TAU * lead * t) + 0.3 * sin(TAU * lead * 2.0 * t)) * 0.03 * minf(1.0, bt * 0.8)
	var kt := fmod(t, beat)
	if kt < 0.25:
		s += sin(TAU * (90.0 - kt * 120.0) * kt) * exp(-kt * 10.0) * 0.16
	var ht := fmod(t + beat * 0.5, beat)
	if ht < 0.05:
		s += (randf() * 2.0 - 1.0) * exp(-ht * 60.0) * 0.04
	return s

func _thunderhead_sample(t: float, _i: int) -> float:
	# The Thunderhead: hammering 140 bpm, a buzzing square bass, electric zaps and a crash on each bar
	var beat := 60.0 / 140.0
	var bar := int(t / (beat * 4.0)) % 4
	var roots := [55.0, 55.0, 49.0, 58.27]
	var f: float = roots[bar]
	var sixteenth := beat * 0.25
	var st := fmod(t, sixteenth)
	var pat := [1, 0, 1, 0, 1, 1, 0, 1, 1, 0, 1, 0, 1, 1, 1, 0]
	var s := 0.0
	if pat[int(t / sixteenth) % 16] == 1:
		s += _sq(t, f) * exp(-st * 10.0) * 0.09
	s += _sq(t, f * 3.0 * (1.0 + 0.004 * sin(TAU * 6.0 * t))) * 0.018
	var zt := fmod(t, beat * 2.0) - beat * 1.5
	if zt > 0.0 and zt < 0.12:
		s += sin(TAU * (2400.0 - zt * 14000.0) * zt) * (1.0 - zt / 0.12) * 0.05
	var kt := fmod(t, beat)
	if kt < 0.25:
		s += sin(TAU * (70.0 - kt * 80.0) * kt) * exp(-kt * 11.0) * 0.28
	var snt := fmod(t + beat, beat * 2.0)
	if snt < 0.15:
		s += (randf() * 2.0 - 1.0) * exp(-snt * 22.0) * 0.12
	var ct := fmod(t, beat * 4.0)
	if ct < 0.8:
		s += (randf() * 2.0 - 1.0) * exp(-ct * 4.5) * 0.06
	return s

func _sq(t: float, f: float) -> float:
	return 1.0 if fmod(t * f, 1.0) < 0.5 else -1.0

func _env(t: float, attack: float, length: float) -> float:
	if t < attack:
		return t / attack
	return clamp(1.0 - (t - attack) / (length - attack), 0.0, 1.0)

func _arp(t: float, notes: Array, step: float) -> float:
	var i: int = min(int(t / step), notes.size() - 1)
	return sin(TAU * notes[i] * t) + 0.3 * sin(TAU * notes[i] * 2.0 * t)

func _wav(length: float, gen: Callable) -> AudioStreamWAV:
	var n := int(length * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v: float = clamp(gen.call(float(i) / RATE, i), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func _loop(length: float, gen: Callable) -> AudioStreamWAV:
	var w := _wav(length, gen)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = int(length * RATE)
	return w
