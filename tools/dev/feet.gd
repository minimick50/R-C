extends RefCounted
## Do feet stay where they are put? Everybody in WHO walks on the spot at each speed. While a foot carries them it goes back under the body, and the body ought
## to go forward by just as much: prints how long a stride the legs make, how long a one they are given, and how much of it is sliding.
const WHO := ["hero", "Nettie", "Mags", "Bo", "Dez", "Pell", "Kito", "Clementine Postle", "Rook Adeyemi"]
func run(L) -> void:
	L.get_viewport().disable_3d = true
	var s = await L.arena(Vector3(0, 0, 30))
	for who in WHO:
		var h := Humanoid.new()
		s.add_child(h)
		h.build({"hero": true} if who == "hero" else Cast.style(who, {}))
		for v: float in ([0.8, 1.4, 2.2, 3.0, 4.0, 5.5, 8.5, 12.0] if who == "hero" else [h.stroll()]):
			h.speed = v
			await L.wait(1.0)
			var skel: Skeleton3D = h.find_children("*", "Skeleton3D", true, false)[0]
			var foot := skel.find_bone("foot_r")
			var hips := (skel.global_transform * skel.get_bone_global_rest(skel.find_bone("hips"))).origin.y
			var was_z := 0.0
			var was_p := 0.0
			var back := 0.0
			var turn := 0.0
			var given := 0.0
			var low := INF
			var pts := []
			for k in 400:
				await L.get_tree().process_frame
				var o: Vector3 = skel.global_transform * skel.get_bone_global_pose(foot).origin
				var p: float = h._rig._phase
				pts.append([o.y, o.z, p])
				low = minf(low, o.y)
			for k in range(1, pts.size()):
				var dp: float = fposmod(pts[k][2] - pts[k - 1][2], 1.0)
				given += dp
				# Down, and on its way back
				if pts[k][0] < low + 0.035 and pts[k][1] < pts[k - 1][1]:
					back += pts[k - 1][1] - pts[k][1]
					turn += dp
			var makes := back / maxf(turn, 0.001)
			var gets: float = v * (pts.size() - 1) / 60.0 / given
			print("FEET %-18s %4.1f m/s: legs make %.2f m a stride, are given %.2f: %+3.0f%% sliding; %.1f steps a second, hips %.2f m up" % [who, v, makes, gets, 100.0 * (gets - makes) / gets, 2.0 * v / gets, hips])
		h.queue_free()
		await L.wait(0.1)
