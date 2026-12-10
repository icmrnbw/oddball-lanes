extends Node
## Dev test: `godot -- meleetest` checks that every melee unit at every level
## lands a hit on every target type in a 1v1 lane.
func _ready() -> void:
	if not "meleetest" in OS.get_cmdline_user_args():
		queue_free(); return
	_run()
func _run() -> void:
	Save.d.tutorial = false
	await get_tree().create_timer(1.0).timeout
	var main = get_tree().current_scene
	main.go("search")
	await get_tree().create_timer(7.0).timeout
	var b = main.current
	var fails := []
	for att in ["golem", "frog", "bees", "cactus", "courier", "biker"]:
		for lv in [1, 2, 3]:
			for tgt in ["frog", "bees", "golem", "owl", "biker", "courier", "hacker"]:
				for li in 3:
					b.G.lanes[li].p = []; b.G.lanes[li].b = []
				b.G.lanes[1].p = [{"id": att, "lv": lv}]
				b.G.lanes[1].b = [{"id": tgt, "lv": 3}]
				b.G.fx = []
				b.G.phase = "battle"; b.G.t = 0.0; b.G.heal_count = {}; b.G.ended = true
				b.start_battle()
				b.G.ended = true
				var foes := []
				for u in b.G.units:
					if u.side == "p":
						u.dmg = 0.001
					else:
						foes.append(u)
						u.dmg = 0.0; u.heal = 0.0
						u.y = u.r  # rivals pinned at the very top edge, like the report
						if att == "cactus": u.spd = 0.0
				for u in b.G.units:
					if u.side == "p" and att == "cactus": u.y = foes[0].y + (u.r + foes[0].r)
				var hp0 := 0.0
				for f in foes: hp0 += f.hp
				var hp := hp0
				var landed := false
				for i in 60 * 25:
					b.step(1.0 / 60.0)
					# any rival body counts, the hacker's drones included
					landed = b.G.units.any(func(o): return o.side == "b" and o.hp < o.max)
					if landed: break
				if not landed: fails.append("%s lv%d -> %s" % [att, lv, tgt])
	print("MELEETEST fails=", fails)
	get_tree().quit(0)
