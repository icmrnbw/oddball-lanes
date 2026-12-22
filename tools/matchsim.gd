extends Node
## Dev tool: `godot -- matchsim [n] [me=0.6] [foe=0.6] [lv=5] [foelv=5]` plays whole matches with
## no rendering, the draft bot on both sides, and prints the left side's win rate.
## me / foe: draft skill 0..1; lv / foelv: upgrade level of every fighter.
## Add as an autoload after Sfx while using it.
const DT := 1.0 / 60.0

func _ready() -> void:
	if not "matchsim" in OS.get_cmdline_user_args():
		queue_free(); return
	_run.call_deferred()

func _run() -> void:
	var n := 30
	var o := {"me": 0.6, "foe": 0.6, "lv": 5.0, "foelv": 5.0}
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int(): n = int(a)
		var kv := a.split("=")
		if kv.size() == 2 and o.has(kv[0]): o[kv[0]] = float(kv[1])
	Save.d.tutorial = false
	Save.d.quests = []
	var levels := {}
	for id in Critters.IDS:
		Save.d.units[id].unlocked = true
		Save.d.units[id].level = int(o.lv)
		levels[id] = int(o.foelv)
	await get_tree().create_timer(0.5).timeout
	var main = get_tree().current_scene
	main.go("battle", {"name": "Sim", "trophies": 0, "avatar": "golem", "frame": 0, "levels": levels, "skill": o.foe})
	await get_tree().create_timer(0.8).timeout
	var b = main.current
	var score := 0.0
	var rounds := 0
	var skips := 0
	var t0 := Time.get_ticks_msec()
	for m in n:
		b.new_game()
		var guard := 0
		while guard < 20:
			guard += 1
			b._gen += 1   # drop the timers of the real game loop
			for side in b.G.order:
				var ch: Dictionary = b.bot_choice(side, o.me if side == "p" else o.foe)
				if ch.is_empty():
					skips += 1
					continue
				b.place(side, b.G.pool[ch.i], ch.li)
				b.G.pool[ch.i].taken = side
			b.G.turn = b.G.order.size()
			b.G.fx = []
			b.G.result = [null, null, null]
			b.start_battle()
			b.G.ended = true
			for s in 60 * 31:
				b.step(DT)
				b.G.fx = []
				if b.G.result.all(func(r): return r != null): break
			b._gen += 1
			b.end_round()
			b._gen += 1
			if b.G.hearts.p <= 0 or b.G.hearts.b <= 0 or b.G.round >= 14: break
			b.G.round += 1
			b.start_draft()
			await get_tree().process_frame
		rounds += b.G.round
		score += 1.0 if b.G.hearts.p > b.G.hearts.b else (0.5 if b.G.hearts.p == b.G.hearts.b else 0.0)
	print("MATCHSIM %s n=%d win=%.0f%% rounds=%.1f skips=%d ms=%d" % [o, n, 100.0 * score / n, float(rounds) / n, skips, Time.get_ticks_msec() - t0])
	get_tree().quit()
