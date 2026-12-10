extends Node
## Dev tool: `godot -- fightshot` stages a fight with the newer fighters and
## saves screenshots to /tmp/shots/f*.png.
func _ready() -> void:
	if not "fightshot" in OS.get_cmdline_user_args():
		queue_free(); return
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Save.d.tutorial = false
	Save.d.settings.lang = "ru"
	await get_tree().create_timer(1.0).timeout
	var main = get_tree().current_scene
	main.go("battle", {"name": "Bot", "trophies": 100, "avatar": "golem", "frame": 0, "levels": {}, "skill": 0.5})
	await get_tree().create_timer(1.0).timeout
	var b = main.current
	b._gen += 1
	b.G.lanes[0].p = [{"id": "courier", "lv": 3}, {"id": "coach", "lv": 2}]
	b.G.lanes[0].b = [{"id": "owl", "lv": 2}, {"id": "witch", "lv": 1}, {"id": "golem", "lv": 1}]
	b.G.lanes[1].p = [{"id": "hacker", "lv": 3}, {"id": "paparazzi", "lv": 3}]
	b.G.lanes[1].b = [{"id": "biker", "lv": 2}, {"id": "frog", "lv": 1}]
	b.G.lanes[2].p = [{"id": "lineman", "lv": 3}, {"id": "pyro", "lv": 2}]
	b.G.lanes[2].b = [{"id": "bees", "lv": 2}, {"id": "pyro", "lv": 1}]
	b.G.phase = "draft"
	b._rebuild_plan()
	await get_tree().create_timer(3.0).timeout
	await _shot("f0_plan")
	b.G.turn = 99
	b.start_battle()
	var marks := [0.45, 0.9, 1.6, 2.4, 3.4, 4.6, 6.0, 8.0]
	var k := 0
	while k < marks.size():
		await get_tree().process_frame
		if b.G.t >= marks[k]:
			await _shot("f%d" % (k + 1))
			k += 1
	get_tree().quit()

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)
	print("shot ", n)
