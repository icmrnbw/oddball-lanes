extends Node
## Dev helper: `godot -- uishots [ru|en]` saves the states that are hard to reach by hand:
## round banners, a full board, the battle tray, the result screens, the pause menu and the rules.
var main
var out := OS.get_environment("HOME") + "/shots"
func _ready() -> void:
	if not "uishots" in OS.get_cmdline_user_args():
		queue_free(); return
	_run.call_deferred()
func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
## Every card description has to fit the two lines of a card, in both languages.
func _card_texts(b) -> void:
	var w: float = b.pool_grid.get_child(0).size.x - 12.0
	var f := UI.bold_font()
	for lg in ["ru", "en"]:
		Save.d.settings.lang = lg
		var all := {}
		for id in Critters.IDS: all[id] = Battle.unit_text(id)
		for id in Battle.T: all[id] = Battle.trick_text(id)
		for id in all:
			var p := TextParagraph.new()
			p.width = w
			p.add_string(all[id], f, 16)
			if p.get_line_count() > 2: print("UISHOTS FAIL card text too long: ", lg, " ", id, " ", all[id])
	Save.d.settings.lang = "en" if "en" in OS.get_cmdline_user_args() else "ru"
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var lang := "en" if "en" in OS.get_cmdline_user_args() else "ru"
	Save.d.settings.lang = lang
	Save.d.tutorial = false
	Save.d.stats.games = 5
	for id in Critters.IDS: Save.d.units[id].unlocked = true
	Save.d.trophies = 4720; Save.d.best = 4720
	get_tree().reload_current_scene()
	await _wait(0.5)
	main = get_tree().current_scene
	var opp := {"name": "CaptainNoodle987", "trophies": 4700, "avatar": "biker", "frame": 2, "levels": {}, "skill": 0.5}
	main.go("battle", opp)
	await _wait(0.8)
	var b = main.current
	b._gen += 1
	var ids := ["golem", "bees", "biker", "tort", "witch", "paparazzi", "pyro", "hacker", "owl", "coach", "lineman", "cactus"]
	for li in 3:
		for k in 4:
			b.G.lanes[li].p.append({"id": ids[li * 4 + k], "lv": 1 + (k + li) % 3})
			b.G.lanes[li].b.append({"id": ids[(li * 4 + k + 5) % 12], "lv": 1 + (k + li + 1) % 3})
	b.G.lanes[0].buf.p = {"sh": 0.9, "ha": 0.5}
	b.G.turn = b.G.order.find("p")
	b._render_pool(); b._rebuild_plan()
	b.card_click(0)
	await _wait(5.0)
	await _shot("u1_fullboard")
	_card_texts(b)
	b.start_battle()
	await _wait(3.5)
	await _shot("u2_battle")
	b._toggle_pause()
	await get_tree().process_frame
	await _shot("u3_pause")
	b._toggle_pause()
	b._gen += 1
	b.G.result = ["p", "p", "p"]
	b.end_round()
	await _wait(0.9)
	print("UISHOTS banner ", b.banner.modulate.a, b.banner.get_rect(), b.banner_title.get_rect(), b.banner_sub.get_rect(), b.banner.scale)
	await _shot("u4_banner")
	b._gen += 1
	var info := {"rounds": 9, "hearts": [2, 0], "stats": {}}
	var cards := {}
	for id in Critters.IDS: cards[id] = 1
	main.go("result", {"res": "win", "opp": opp, "info": info, "dt": 31, "coins": 74, "cards": cards, "arena_up": true, "arena": 9, "new_units": ["coach"], "before": 4690})
	await _wait(2.0)
	await _shot("u5_result")
	main.go("result", {"res": "loss", "opp": opp, "info": info, "dt": -18, "coins": 23, "cards": {}, "arena_up": false, "arena": 9, "new_units": [], "before": 4738})
	await _wait(2.0)
	await _shot("u6_loss")
	main.go("shop")
	await _wait(1.5)
	await _shot("u7_shop")
	Save.d.best = 1300
	main.go("road")
	await _wait(1.0)
	await _shot("u8_road")
	main.go("settings")
	await _wait(0.5)
	Screen.show_rules(main)
	await _wait(0.5)
	await _shot("u9_rules")
	main.go("home")
	await _wait(1.5)
	await _shot("u10_home")
	get_tree().quit()
