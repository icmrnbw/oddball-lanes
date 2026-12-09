extends Node
## Dev test: `godot -- viewertest` taps a fighter picture, checks the viewer
## opens (and that a drag does not open it), cycles levels/animations, shoots.
func _ready() -> void:
	if not "viewertest" in OS.get_cmdline_user_args():
		queue_free(); return
	_run()
func _ev(e: InputEvent) -> void:
	Input.parse_input_event(e)
	await get_tree().process_frame
func _touch(p: Vector2, down: bool) -> void:
	var t := InputEventScreenTouch.new(); t.position = get_viewport().get_final_transform() * p; t.pressed = down
	await _ev(t)
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)
func _run() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Save.d.tutorial = false
	Save.d.settings.lang = "ru"
	await get_tree().create_timer(1.5).timeout
	var main = get_tree().current_scene
	main.go("units")
	await get_tree().create_timer(1.0).timeout
	var sc: ScrollContainer = main.current.find_children("*", "ScrollContainer", true, false)[0]
	var r := sc.get_global_rect()
	var p := r.position + Vector2(r.size.x * 0.25, 330)
	# drag from the picture: must scroll, must not open
	var T := get_viewport().get_final_transform()
	await _touch(p, true)
	for i in 10:
		var d := InputEventScreenDrag.new(); d.position = T * (p + Vector2(0, -40 * (i + 1))); d.relative = T.basis_xform(Vector2(0, -40))
		await _ev(d)
	await _touch(p + Vector2(0, -400), false)
	await get_tree().create_timer(0.3).timeout
	var tb := Time.get_ticks_msec()
	for i in 60: await get_tree().process_frame
	print("VIEWERTEST baseline 60 frames ms=", Time.get_ticks_msec() - tb)
	var opened_on_drag := main.get_child(main.get_child_count() - 1) is ColorRect
	print("VIEWERTEST scrolled=", sc.scroll_vertical, " opened_on_drag=", opened_on_drag)
	sc.scroll_vertical = 0
	await get_tree().create_timer(0.3).timeout
	await _touch(p, true); await _touch(p, false)
	await get_tree().create_timer(0.5).timeout
	var dim = main.get_child(main.get_child_count() - 1)
	print("VIEWERTEST opened=", dim is ColorRect)
	if not dim is ColorRect: get_tree().quit(1); return
	var btns: Array = dim.find_children("*", "Button", true, false)
	await _shot("v_lv1_idle")
	btns[2].pressed.emit()  # Lv 3
	btns[5].pressed.emit()  # attack
	await get_tree().create_timer(0.6).timeout
	await _shot("v_lv3_attack")
	btns[1].pressed.emit(); btns[4].pressed.emit()  # Lv 2 walk
	await get_tree().create_timer(0.5).timeout
	await _shot("v_lv2_walk")
	btns[7].pressed.emit()  # fuse
	await get_tree().create_timer(0.8).timeout
	btns[8].pressed.emit()  # death
	await get_tree().create_timer(0.5).timeout
	await _shot("v_lv2_death")
	var t0 := Time.get_ticks_msec()
	for i in 60: await get_tree().process_frame
	print("VIEWERTEST 60 frames ms=", Time.get_ticks_msec() - t0)
	btns[btns.size() - 1].pressed.emit()
	await get_tree().create_timer(0.3).timeout
	print("VIEWERTEST closed=", not is_instance_valid(dim))
	get_tree().quit()
