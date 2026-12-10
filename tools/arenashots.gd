extends Node
## Dev tool: `godot -- arenashots [0,5,9] [home]` saves each arena's battle
## board with a few fighters on it to /tmp/shots/arena_NN.png and prints how
## long each floor takes to draw. "home" also shoots the home and road screens.
## Add as an autoload after Sfx while using it.
const BW := 688.0
const BH := 1000.0

class Timed extends Node2D:
	var i := 0
	var w := 0.0
	var h := 0.0
	var ms := -1.0
	func _draw() -> void:
		var t0 := Time.get_ticks_usec()
		ArenaArt.draw_floor(Cv.new(self), i, w, h)
		ms = (Time.get_ticks_usec() - t0) / 1000.0

class Amb extends Node2D:
	var i := 0
	var w := 0.0
	var h := 0.0
	var t := 0.0
	func _process(d: float) -> void:
		t += d
		queue_redraw()
	func _draw() -> void:
		ArenaArt.draw_ambient(Cv.new(self), i, w, h, t)

func _ready() -> void:
	if not "arenashots" in OS.get_cmdline_user_args():
		queue_free(); return
	_run.call_deferred()

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)
	print("shot ", n)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Save.d.tutorial = false
	Save.d.settings.lang = "ru"
	for id in Critters.IDS: Save.d.units[id].unlocked = true
	await get_tree().create_timer(1.0).timeout
	var main = get_tree().current_scene
	var list: Array = range(Save.ARENAS.size())
	for a in OS.get_cmdline_user_args():
		if "," in a or a.is_valid_int(): list = Array(a.split(",")).map(func(x): return int(x))
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color("#ff8a1f")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	for i in list:
		var holder := Node2D.new()
		holder.position = Vector2(16, 90)
		layer.add_child(holder)
		var tm := Timed.new()
		tm.i = i; tm.w = BW; tm.h = BH
		holder.add_child(tm)
		await get_tree().process_frame
		await get_tree().process_frame
		var ms := tm.ms
		tm.queue_free()
		var fl = Battle.ArenaFloor.new()
		fl.arena = i
		holder.add_child(fl)
		var t0 := Time.get_ticks_msec()
		fl.set_board(BW, BH)
		while fl.tex == null and Time.get_ticks_msec() - t0 < 5000:
			await get_tree().process_frame
		var am := Amb.new()
		am.i = i; am.w = BW; am.h = BH
		holder.add_child(am)
		var units := [["golem", 2, "p", 0, 0.66], ["bees", 1, "b", 0, 0.44], ["tort", 1, "p", 1, 0.86], ["owl", 3, "b", 1, 0.16],
			["biker", 2, "p", 2, 0.58], ["paparazzi", 1, "b", 2, 0.4], ["witch", 1, "p", 2, 0.86]]
		for u in units:
			var cv := CritterView.new()
			cv.id = u[0]; cv.lv = u[1]; cv.side = u[2]; cv.r = 36.0
			cv.position = Vector2((u[3] + 0.5) * BW / 3.0, BH * u[4])
			holder.add_child(cv)
		var frame := Panel.new()
		var fs := StyleBoxFlat.new()
		fs.draw_center = false
		fs.border_color = Color("#3a1a0b"); fs.set_border_width_all(5); fs.set_corner_radius_all(22)
		frame.add_theme_stylebox_override("panel", fs)
		frame.position = Vector2(16, 90)
		frame.size = Vector2(BW, BH)
		layer.add_child(frame)
		var lbl := UI.outlined("%d. %s · %.0f мс" % [i + 1, Save.arena_name(i), ms], 34)
		lbl.position = Vector2(16, 20)
		lbl.size = Vector2(BW, 60)
		layer.add_child(lbl)
		await get_tree().create_timer(1.6).timeout
		print("ARENA %2d %-22s draw %6.1f ms, baked in %d ms" % [i, Save.ARENAS[i].en, ms, Time.get_ticks_msec() - t0])
		await _shot("arena_%02d" % i)
		holder.queue_free()
		frame.queue_free()
		lbl.queue_free()
		await get_tree().process_frame
	layer.queue_free()
	if "home" in OS.get_cmdline_user_args():
		for i in list:
			Save.d.trophies = Save.ARENAS[i].min + 10
			Save.d.best = maxi(int(Save.d.best), int(Save.d.trophies))
			main.go("home")
			await get_tree().create_timer(2.0).timeout
			await _shot("arena_home_%02d" % i)
		main.go("road")
		await get_tree().create_timer(2.5).timeout
		await _shot("arena_road")
		main.go("search")
		await get_tree().create_timer(1.5).timeout
		await _shot("arena_search")
	get_tree().quit()
