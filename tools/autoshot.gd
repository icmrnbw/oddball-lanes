extends Node
## Dev helper: `godot -- shots` walks through the screens and saves screenshots
## to /tmp/shots, then quits. Does nothing in normal runs.

var main
func _ready() -> void:
	if not "shots" in OS.get_cmdline_user_args():
		queue_free()
		return
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	_run()

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)
	print("shot ", n)

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _run() -> void:
	if "ru" in OS.get_cmdline_user_args(): Save.d.settings.lang = "ru"
	else: Save.d.settings.lang = "en"
	get_tree().reload_current_scene()
	Save.d.tutorial = "tut" in OS.get_cmdline_user_args()
	Save.d.coins = 900; Save.d.gems = 200; Save.d.trophies = 140; Save.d.best = 160
	Save.d.units.golem.cards = 5
	if "all" in OS.get_cmdline_user_args():
		for id in Critters.IDS: Save.d.units[id].unlocked = true
	await _wait(1.5)
	main = get_tree().current_scene
	await _wait(2.0)
	await _shot("01_home")
	for s in ["units", "shop", "quests", "profile", "settings", "road"]:
		main.go(s)
		await _wait(1.5)
		await _shot("02_" + s)
	main.go("search")
	await _wait(1.0)
	await _shot("03_search")
	await _wait(4.5)
	await _shot("04_found")
	await _wait(2.0)
	var b = main.current
	await _shot("05_draft")
	# play the draft automatically: always pick the first legal card + lane
	var t := 0.0
	while t < 60.0 and is_instance_valid(b) and b.G.phase != "battle":
		if b.G.phase == "draft" and b.G.turn < b.G.order.size() and b.G.order[b.G.turn] == "p":
			for i in b.G.pool.size():
				var c = b.G.pool[i]
				if c.taken != "": continue
				var done := false
				for li in 3:
					if b.can_place("p", c, li):
						b.card_click(i)
						await _wait(0.4)
						if t < 1: await _shot("06_selected")
						b.place("p", c, li); c.taken = "p"; b.G.sel = -1; b.G.turn += 1; b._render_pool(); b.next_turn()
						done = true
						break
				if done: break
		await _wait(0.3)
		t += 0.3
	await _wait(2.5)
	await _shot("07_plan_full")
	await _wait(3.0)
	await _shot("08_battle")
	await _wait(2.0)
	await _shot("09_battle2")
	b.G.speed = 2
	var tt := 0.0
	while is_instance_valid(b) and main.current == b and tt < 200:
		if b.G.phase == "draft" and b.G.turn < b.G.order.size() and b.G.order[b.G.turn] == "p":
			for i in b.G.pool.size():
				var c = b.G.pool[i]
				if c.taken != "": continue
				var done := false
				for li in 3:
					if b.can_place("p", c, li):
						b.place("p", c, li); c.taken = "p"; b.G.turn += 1; b._render_pool(); b.next_turn()
						done = true
						break
				if done: break
		await _wait(0.25)
		tt += 0.25
	await _wait(1.0)
	await _shot("10_result")
	print("done")
	get_tree().quit()
