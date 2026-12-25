extends RefCounted
## Every piece is there, loops and is long enough; a world's tune goes on after a fight, and a boss starts his from the top.
func run(L) -> void:
	await L.wait(0.2)
	var short := []
	for f in DirAccess.get_files_at("res://assets/music"):
		if not f.ends_with(".ogg.import") or f.begins_with("st_"):
			continue
		var s: AudioStreamOggVorbis = load("res://assets/music/" + f.trim_suffix(".import"))
		if not s.loop or s.get_length() < 70.0:
			short.append("%s %.0f s loop %s" % [f.trim_suffix(".ogg.import"), s.get_length(), s.loop])
	print("MUSIC too short or not looping: ", short)
	var tunes := [["haven", 0.0], ["battle", 0.0], ["haven", -1.0], ["titan", 0.0], ["battle", -1.0], ["titan", 0.0]]
	var left := {}
	for t in tunes:
		Sfx.set_music(t[0])
		await L.wait(0.1)
		var at: float = Sfx.music.get_playback_position()
		print("MUSIC ", t[0], " starts at %.1f, expected %.1f" % [at, left.get(t[0], 0.0) if t[1] < 0.0 else 0.0])
		await L.wait(3.0)
		left[t[0]] = Sfx.music.get_playback_position()
