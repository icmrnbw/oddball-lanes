extends Node
## Dev test: `godot -- touchtest` plays the draft by sending real screen-touch
## events (as on a phone), then reports whether picks landed.
func _ready() -> void:
	if not "touchtest" in OS.get_cmdline_user_args():
		queue_free(); return
	_run()
func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
func _tap(pos: Vector2) -> void:
	pos = get_viewport().get_final_transform() * pos
	var d := InputEventScreenTouch.new(); d.index = 0; d.position = pos; d.pressed = true
	Input.parse_input_event(d)
	await get_tree().process_frame
	var u := InputEventScreenTouch.new(); u.index = 0; u.position = pos; u.pressed = false
	Input.parse_input_event(u)
	await get_tree().process_frame
	await get_tree().process_frame
func _run() -> void:
	Save.d.tutorial = false
	await _wait(1.5)
	var main = get_tree().current_scene
	main.go("search")
	await _wait(7.0)
	var b = main.current
	var picks := 0
	var t := 0.0
	while t < 40.0 and is_instance_valid(b) and b.G.phase != "battle":
		if b.G.phase == "draft" and b.G.sel == -1 and b.G.turn < b.G.order.size() and b.G.order[b.G.turn] == "p":
			for i in b.G.pool.size():
				var c = b.G.pool[i]
				if c.taken != "": continue
				var lane := -1
				for li in 3:
					if b.can_place("p", c, li): lane = li; break
				if lane == -1: continue
				var cards: Array = b.pool_grid.get_children()
				# tap the card button
				var btn: Control = cards[i] if i < cards.size() else null
				if btn == null:
					print("TOUCHTEST no card control"); get_tree().quit(1); return
				print("TOUCHTEST cards=", cards.size(), " pool=", b.G.pool.size(), " rect=", btn.get_global_rect(), " vp=", get_viewport().get_visible_rect(), " cls=", btn.get_class())
				await _tap(btn.get_global_rect().get_center())
				await _wait(0.3)
				if b.G.sel != i:
					print("TOUCHTEST card tap failed sel=", b.G.sel); get_tree().quit(1); return
				var r: Rect2 = b.board_wrap.get_global_rect()
				var own_top: bool = false
				var p := Vector2(r.position.x + r.size.x * (lane + 0.5) / 3.0, r.position.y + r.size.y * 0.75)
				var before: int = b.G.turn
				await _tap(p)
				await _wait(0.3)
				if b.G.turn == before:
					print("TOUCHTEST board tap failed at ", p); get_tree().quit(1); return
				picks += 1
				break
		await _wait(0.2); t += 0.2
	print("TOUCHTEST OK picks=", picks, " phase=", b.G.phase)
	get_tree().quit(0)
