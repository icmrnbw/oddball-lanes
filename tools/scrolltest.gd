extends Node
## Dev test: `godot -- scrolltest` drags the Fighters list with touch events
## (starting on a picture and on a button) and taps a button inside it.
func _ready() -> void:
	if not "scrolltest" in OS.get_cmdline_user_args():
		queue_free(); return
	_run()
func _ev(e: InputEvent) -> void:
	Input.parse_input_event(e)
	await get_tree().process_frame
func _drag(from: Vector2, dy: float) -> void:
	var T := get_viewport().get_final_transform()
	var t := InputEventScreenTouch.new(); t.position = T * from; t.pressed = true
	await _ev(t)
	var steps := 12
	for i in steps:
		var d := InputEventScreenDrag.new()
		d.position = T * (from + Vector2(0, dy * (i + 1) / steps))
		d.relative = T.basis_xform(Vector2(0, dy / steps))
		d.velocity = d.relative * 60
		await _ev(d)
	var u := InputEventScreenTouch.new(); u.position = T * (from + Vector2(0, dy)); u.pressed = false
	await _ev(u)
	for i in 10: await get_tree().process_frame
func _run() -> void:
	Save.d.tutorial = false
	await get_tree().create_timer(1.5).timeout
	var main = get_tree().current_scene
	Save.d.coins = 999
	for q in Critters.IDS: Save.d.units[q].cards = 5
	main.go("units")
	await get_tree().create_timer(1.0).timeout
	var sc: ScrollContainer = main.current.find_children("*", "ScrollContainer", true, false)[0]
	var r := sc.get_global_rect()
	print("SCROLLTEST max=", sc.get_v_scroll_bar().max_value - sc.get_v_scroll_bar().page)
	await _drag(r.position + Vector2(r.size.x * 0.25, r.size.y * 0.45), -500)
	var a := sc.scroll_vertical
	sc.scroll_vertical = 0
	await get_tree().process_frame
	var btn: Button = null
	for b in sc.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and sc.get_global_rect().encloses(b.get_global_rect()): btn = b; break
	await _drag(btn.get_global_rect().get_center(), -500)
	var bb := sc.scroll_vertical
	print("SCROLLTEST a=", a, " bb=", bb, " btn_valid=", is_instance_valid(btn))
	if not is_instance_valid(btn): get_tree().quit(); return
	sc.scroll_vertical = 0
	await get_tree().process_frame
	var got := [false]
	btn.pressed.connect(func(): got[0] = true)
	var T := get_viewport().get_final_transform()
	var p := btn.get_global_rect().get_center()
	var t := InputEventScreenTouch.new(); t.position = T * p; t.pressed = true
	await _ev(t)
	var u := InputEventScreenTouch.new(); u.position = T * p; u.pressed = false
	await _ev(u)
	await get_tree().process_frame
	print("SCROLLTEST drag_on_picture=", a, " drag_on_button=", bb, " tap_button=", got[0], " rebuilt=", not is_instance_valid(btn))
	get_tree().quit()
