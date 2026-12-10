extends Node
## Dev test: `godot -- drafttest` checks the draft can't soft-lock:
## own tricks fit empty lanes, and a pick with nothing playable is skipped.
func _ready() -> void:
	if not "drafttest" in OS.get_cmdline_user_args():
		queue_free(); return
	_run()
func _run() -> void:
	Save.d.tutorial = false
	await get_tree().create_timer(1.0).timeout
	var main = get_tree().current_scene
	main.go("search")
	await get_tree().create_timer(7.0).timeout
	var b = main.current
	b._gen += 1  # stop any pending bot turn
	for li in 3:
		b.G.lanes[li].p = []; b.G.lanes[li].b = []
	b.G.lanes[0].b = [{"id": "owl", "lv": 1}]
	var sauce := {"kind": "t", "id": "sauce", "lv": 1, "taken": ""}
	print("DRAFTTEST sauce_on_empty_lane=", b.can_place("p", sauce, 1))
	# only a Thunder Jar left and the rival has nobody: must skip
	b.G.lanes[0].b = []
	b.G.phase = "draft"
	b.G.pool = [{"kind": "t", "id": "jar", "lv": 1, "taken": ""}, {"kind": "u", "id": "golem", "lv": 1, "taken": "b"}]
	b.G.order = ["p", "b"]
	b.G.turn = 0
	b._render_pool()
	b.next_turn()
	print("DRAFTTEST skipped=", b.G.turn == 1, " prompt=", b.prompt_lbl.text)
	await get_tree().create_timer(4.0).timeout
	print("DRAFTTEST continued phase=", b.G.phase, " turn=", b.G.turn)
	get_tree().quit()
