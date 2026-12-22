extends Node
## Dev test: `godot -- tiptest [ru|en]` starts a new profile, plays the first match by touch-free
## calls, checks each first-match tip and that tips stop after the match; saves screenshots.
var main
var fails := []
var out := OS.get_environment("HOME") + "/shots"
func _ready() -> void:
	if not "tiptest" in OS.get_cmdline_user_args():
		queue_free(); return
	_run.call_deferred()
func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
func _check(what: String, ok: bool, info = "") -> void:
	print("TIPTEST ", "ok   " if ok else "FAIL ", what, "  ", info)
	if not ok: fails.append(what)
func _shot(n: String) -> void:
	await _wait(0.3)
	_check("tip fits the top of the board", main.current.tip_box.size.y < 220.0, main.current.tip_box.size)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
func _until_turn(b) -> void:
	for i in 200:
		if b._my_turn() or b.G.phase == "battle": return
		await _wait(0.1)
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	Save.d = Save.default_data()
	Save.d.settings.lang = "en" if "en" in OS.get_cmdline_user_args() else "ru"
	Save.refresh_daily()
	get_tree().reload_current_scene()
	await _wait(0.6)
	main = get_tree().current_scene
	var o := SearchScreen.make_opponent()
	_check("first opponent is easy", o.skill == 0.0 and o.levels.values().max() == 1, o.skill)
	main.go("battle", o)
	await _wait(1.5)
	var b = main.current
	_check("player picks first", b._my_turn())
	_check("tip 1", b.tip_box.visible and b.tip_arrow.visible, b.tip_lbl.text)
	await _shot("t1")
	for k in 3:
		await _until_turn(b)
		await _wait(0.2)
		var t: String = b.tip_lbl.text
		_check("tip for pick %d" % (k + 1), b.tip_box.visible, t)
		if k > 0: await _shot("t%d" % (k + 2))
		for i in b.G.pool.size():
			if b.G.pool[i].taken == "" and b.can_place("p", b.G.pool[i], k):
				b.card_click(i)
				break
		if k == 0:
			_check("tip 2 after the card", b.tip_lbl.text != t and b.tip_arrow.visible, b.tip_lbl.text)
			await _shot("t2")
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = true
		ev.position = Vector2(b.lane_x(k), b.H * 0.75)
		b._board_input(ev)
	for i in 100:
		if b.G.phase == "battle": break
		await _wait(0.1)
	await _wait(0.5)
	_check("no tip in the fight", not b.tip_box.visible and b.lane_panel.visible and not b.pool_grid.visible)
	# a notch: the match has no top bar, so the whole column has to move down
	var y0: float = b.get_global_rect().position.y
	main._safe_top = 70.0
	main._inset()
	await _wait(0.3)
	_check("match clears the notch", absf(b.get_global_rect().position.y - y0 - 70.0) < 1.0, b.get_global_rect())
	b._finish("win")
	await _wait(0.5)
	_check("tips are over", Save.d.tutorial == false and int(Save.d.stats.games) == 1)
	# card packs in the shop
	Save.d.gems = 35
	main.go("shop")
	await _wait(0.3)
	var before := 0
	for id in Critters.IDS: before += int(Save.d.units[id].cards)
	for bt in main.current.find_children("*", "Button", true, false):
		if bt.text in ["30 крист.", "30 gems"]:
			bt.pressed.emit()
			break
	var after := 0
	for id in Critters.IDS: after += int(Save.d.units[id].cards)
	_check("card pack", after == before + 12 and int(Save.d.gems) == 5, [before, after, Save.d.gems])
	Save.reset()
	_check("reset keeps settings", Save.d.tutorial == true and int(Save.d.stats.games) == 0 and Save.d.settings.has("lang"))
	print("TIPTEST fails=", fails)
	get_tree().quit()
