class_name EpisodeEnd
extends CanvasLayer
## The end of an episode: a postcard from that world, stamped, with how things stand beside it, and the choice between staying and the title screen.

const AT := Vector2(424.0, 360.0)

class Table extends Control:
	var pic: Texture2D
	var t := 0.0
	var thud := false
	func _process(delta: float) -> void:
		t += minf(delta, 0.05)
		if not thud and t > 1.0:
			thud = true
			Sfx.play("slam_heavy", -11.0, 1.7)
		if t < 3.0:
			queue_redraw()
	func _draw() -> void:
		var k := size.y / 720.0
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.07, 0.86 * smoothstep(0.0, 0.8, t)))
		var come := 1.0 - pow(1.0 - clampf((t - 0.25) / 0.55, 0.0, 1.0), 3.0)
		Finale.card(self, k, AT + Vector2(0, 660.0 * (1.0 - come)), -0.04 - 0.16 * (1.0 - come), 0.98, pic, "", 1.0)
		var down := clampf((t - 0.88) / 0.13, 0.0, 1.0)
		if down > 0.0:
			Delivered.mark(self, (AT + Vector2(214.0, 128.0)) * k, -0.3, lerpf(2.8, 1.15, down * down) * k, lerpf(0.15, 0.9, down))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## `sides`: how many side missions are done.
static func put(over: Node, card: String, head: String, called: String, line: String, sides: int, all: int, stay_text: String, on_stay: Callable) -> EpisodeEnd:
	var e := EpisodeEnd.new()
	e.layer = 51
	over.add_child(e)
	var table := Table.new()
	table.pic = load("res://assets/postcards/%s.jpg" % card)
	table.set_anchors_preset(Control.PRESET_FULL_RECT)
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e.add_child(table)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 9)
	e.add_child(vb)
	var minutes := int(Game.play_time / 60.0)
	for l in [[head, 21, UI.ORANGE, UI.title_font], [called, 46, UI.CREAM, UI.title_font], [line, 22, UI.CREAM, null], ["", 4, UI.CREAM, null],
			["Level %d     %d credits" % [Game.level, Game.credits], 21, UI.GOLD, UI.bold_font],
			["%d robots taken apart" % Game.enemies_defeated, 21, UI.GOLD, UI.bold_font],
			["%d of %d side missions" % [sides, all], 21, UI.GOLD, UI.bold_font],
			["%d h %02d min on the road" % [minutes / 60, minutes % 60], 21, UI.GOLD, UI.bold_font], ["", 6, UI.CREAM, null]]:
		var lab := UI.label(l[0], l[1], l[2], l[3])
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(lab)
	var stay := Button.new()
	stay.text = stay_text
	stay.pressed.connect(on_stay)
	var menu := Button.new()
	menu.text = "Title screen"
	menu.pressed.connect(func():
		Game.save_game()
		Game.in_menu = true
		e.get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	for b in [stay, menu]:
		b.custom_minimum_size = Vector2(0, 52)
		b.add_theme_font_size_override("font_size", 21)
		vb.add_child(b)
	# Beside the card, however large the window is
	var fit := func() -> void:
		var k := table.size.y / 720.0
		vb.scale = Vector2.ONE * k
		vb.position = Vector2(812.0 * k, 0.0)
		vb.size = Vector2(minf(400.0, table.size.x / k - 860.0), 720.0)
	table.resized.connect(fit)
	fit.call_deferred()
	vb.modulate.a = 0.0
	var t := vb.create_tween()
	t.tween_interval(0.7)
	t.tween_property(vb, "modulate:a", 1.0, 0.6)
	stay.grab_focus()
	return e
