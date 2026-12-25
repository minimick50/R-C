extends RefCounted
## Whom of CC_WORLD=list a conversation can show the face of, with Jax standing where one stands to talk: and if not, what is in the way. CC_FULL=1 names everybody.
func run(L) -> void:
	L.get_viewport().disable_3d = true
	for id in OS.get_environment("CC_WORLD").split(","):
		var w = await L.level(id, {"wait": 3.0, "hud": true, "flags": [id + "_intro", "intro_done"]})
		await L.skip()
		var fine := 0
		var all := 0
		for n in L.get_tree().get_nodes_in_group("npc"):
			if not n.is_visible_in_tree() or n.interact_point == null or n.model == null: continue
			all += 1
			var at: Vector3 = n.interact_point.global_position
			var to: Vector3 = (at - n.model.global_position) * Vector3(1, 0, 1)
			var dir: Vector3 = to.normalized() if to.length() > 0.3 else n.model.global_basis.z
			w.player.respawn(n.model.global_position + dir * 2.4 + Vector3.UP * 0.3, 0.0)
			await L.wait(0.5)
			var c := TalkCam.begin(w.player, n.model)
			var shot: Array = c._shot(n.model)
			if shot.size(): fine += 1
			var why := {}
			for kind in [c._over, c._alone]:
				for s in [1.0, -1.0]:
					for tight in [0.0, 1.0]:
						var t: Transform3D = kind.call(n.model, s, tight)
						var r: String = "clear"
						if not c._sight.roomy(t.origin, 0.22): r = "no room"
						else:
							var hit = w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(t.origin, n.model.face_at(), 1))
							if not hit.is_empty(): r = "solid %s of %s" % [hit["collider"].name, hit["collider"].get_parent().name]
							else:
								for th in c._sight._round:
									if not (th[1] as TriangleMesh).intersect_segment(th[0] * t.origin, th[0] * n.model.face_at()).is_empty():
										r = "drawn, middle %s" % [(th[0] as Transform3D).affine_inverse().origin.snapped(Vector3.ONE * 0.1)]
										break
						if r == "clear":
							var face: Vector3 = n.model.face_at()
							var across: Vector3 = TalkCam.flat(face - t.origin).normalized().cross(Vector3.UP) * 0.24
							for sh in [["down", Vector3.DOWN * 0.3], ["right", across], ["left", -across]]:
								var hit = w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(t.origin, face + sh[1], 1))
								if not hit.is_empty(): r = "%s solid %s at %.1f m" % [sh[0], hit["collider"].get_parent().name, hit["position"].distance_to(face)]
								for th in c._sight._round:
									if r == "clear" and not (th[1] as TriangleMesh).intersect_segment(th[0] * t.origin, th[0] * (face + sh[1])).is_empty():
										var back: Transform3D = (th[0] as Transform3D).affine_inverse()
										var who := "?"
										for g in w.find_children("*", "MeshInstance3D", true, false):
											if g.global_transform.is_equal_approx(back) and g.mesh and g.is_visible_in_tree(): who = "%s in %s/%s cast %d" % [g.name, g.get_parent().get_parent().name, g.get_parent().name, g.cast_shadow]
										r = "%s drawn %s" % [sh[0], who]
							for e in L.get_tree().get_nodes_in_group("npc"):
								var m = e.get("model")
								if r == "clear" and m and m != n.model and m.is_visible_in_tree() and Geometry3D.get_closest_point_to_segment(m.face_at(), t.origin, face).distance_to(m.face_at()) < 0.55: r = "somebody: " + e.name
						why[r] = why.get(r, 0) + 1
			if shot.is_empty() or OS.get_environment("CC_FULL"): print("CHAT %s %s apart %.1f: %s  %s" % [id, n.display_name, TalkCam.flat(n.model.face_at() - w.player.model.face_at()).length(), "shot" if shot.size() else "NONE", why])
			c.free()
		print("CHAT %s: %d of %d can be shown" % [id, fine, all])
