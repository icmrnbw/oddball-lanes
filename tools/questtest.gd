extends Node
## Dev test: `godot -- questtest` checks the daily quests: one of each kind,
## swaps, claims, the weekly chest, streaks, saves from older builds, the
## match roster, and that real matches report their quest events.
## Add as an autoload after Sfx while using it.
var main
var fails := []

func _ready() -> void:
	if not "questtest" in OS.get_cmdline_user_args():
		queue_free(); return
	_run.call_deferred()

func _check(what: String, ok: bool, info = "") -> void:
	print("QUESTTEST ", "ok   " if ok else "FAIL ", what, "  ", info)
	if not ok: fails.append(what)

func _run() -> void:
	Save.d.tutorial = false
	await get_tree().create_timer(0.5).timeout
	main = get_tree().current_scene
	if "shots" in OS.get_cmdline_user_args():
		await _shots()
		get_tree().quit()
		return
	if not "matches" in OS.get_cmdline_user_args():
		_logic()
		_old_save()
		_roster()
	await _matches()
	print("QUESTTEST fails=", fails)
	get_tree().quit()

func _logic() -> void:
	for id in Critters.IDS: Save.d.units[id].unlocked = Save.STARTER.has(id)
	Save.d.quest_day = ""
	Save.refresh_daily()
	var cats: Array = Save.d.quests.map(func(q): return Save.quest_def(q.id).cat)
	_check("three kinds a day", cats == ["gen", "unit", "hard"], cats)
	var bad := 0
	for k in 60:
		Save.d.quest_day = ""
		Save.refresh_daily()
		var u: Dictionary = Save.quest_def(Save.d.quests[1].id)
		if not Save.d.units[u.unit].unlocked: bad += 1
	_check("fighter quests only for owned fighters (60 days)", bad == 0, bad)
	var uq: Dictionary = Save.quest_def(Save.d.quests[1].id)
	_check("quest_units", Save.quest_units() == [uq.unit], Save.quest_units())
	# swaps
	Save.d.gems = 15
	var before: String = Save.d.quests[0].id
	_check("first swap is free", Save.reroll_cost() == 0)
	_check("swap keeps the kind", Save.reroll_quest(0) and Save.d.quests[0].id != before and Save.quest_def(Save.d.quests[0].id).cat == "gen", Save.d.quests[0].id)
	_check("free swap costs nothing", int(Save.d.gems) == 15, Save.d.gems)
	_check("second swap costs gems", Save.reroll_cost() == Save.REROLL_GEMS)
	_check("paid swap", Save.reroll_quest(1) and int(Save.d.gems) == 15 - Save.REROLL_GEMS and Save.quest_def(Save.d.quests[1].id).cat == "unit", Save.d.gems)
	_check("no swap without gems", not Save.can_reroll(2))
	_check("bad index", not Save.can_reroll(7) and Save.claim_quest(-1).is_empty())
	Save.d.gems = 100
	# finish and claim
	var q0: Dictionary = Save.d.quests[0]
	var d0 := Save.quest_def(q0.id)
	Save.quest_event(d0.get("ev", d0.id), int(d0.goal) + 5)
	_check("done at goal, capped", q0.done and int(q0.p) == int(d0.goal), q0)
	_check("no swap once done", not Save.can_reroll(0))
	var coins := int(Save.d.coins)
	var wp := int(Save.d.week_pts)
	var r := Save.claim_quest(0)
	_check("claim pays coins and week points", int(Save.d.coins) == coins + int(d0.get("coins", 0)) and int(Save.d.week_pts) == wp + int(Save.WEEK_PTS.gen), [r, Save.d.week_pts])
	_check("claim only once", Save.claim_quest(0).is_empty())
	var q1: Dictionary = Save.d.quests[1]
	var d1 := Save.quest_def(q1.id)
	var cards := int(Save.d.units[d1.unit].cards)
	Save.quest_event(d1.ev, int(d1.goal))
	r = Save.claim_quest(1)
	_check("fighter quest gives its cards", int(Save.d.units[d1.unit].cards) == cards + Save.QUEST_UNIT_CARDS, r)
	_check("no quest fighters once done", Save.quest_units().is_empty())
	# weekly chest
	Save.d.week_claimed = []
	Save.d.week_pts = 59
	_check("chest shut below 60", not Save.week_chest_ready(0) and Save.claim_week_chest(0).is_empty())
	Save.d.week_pts = 160
	coins = int(Save.d.coins)
	r = Save.claim_week_chest(0)
	_check("chest 1 coins", int(Save.d.coins) == coins + 250 and not Save.week_chest_ready(0), r)
	r = Save.claim_week_chest(1)
	var n := 0
	for k in r.get("cards", {}): n += int(r.cards[k])
	_check("chest 2 cards", n == 25, r)
	_check("chest 3 still shut", not Save.week_chest_ready(2) and Save.claim_week_chest(2).is_empty())
	Save.d.week = "2000-01-03"
	Save.refresh_daily()
	_check("new week starts over", int(Save.d.week_pts) == 0 and Save.d.week_claimed.is_empty() and Save.d.week == Save.week_id(), Save.d.week)
	# streak
	Save.d.quests = [{"id": "streak2", "p": 0, "done": false, "claimed": false}]
	var opp := {"name": "T", "trophies": 0}
	Save.record_match("win", opp, 3, {})
	Save.record_match("loss", opp, 3, {})
	_check("a loss resets the streak", int(Save.d.quests[0].p) == 0, Save.d.quests[0])
	Save.record_match("win", opp, 3, {})
	Save.record_match("draw", opp, 3, {})
	_check("a draw resets the streak", int(Save.d.quests[0].p) == 0, Save.d.quests[0])
	Save.record_match("win", opp, 3, {})
	Save.record_match("win", opp, 3, {})
	_check("two wins in a row", Save.d.quests[0].done, Save.d.quests[0])
	# upgrade event
	Save.d.quests = [{"id": "upgrade", "p": 0, "done": false, "claimed": false}]
	Save.d.coins = 99999
	Save.d.units.golem.cards = 999
	Save.upgrade("golem")
	_check("upgrade counts", Save.d.quests[0].done)

func _old_save() -> void:
	# a save from v0.2.5: three old quests, one finished but not claimed
	var old: Dictionary = Save.d.duplicate(true)
	for k in ["week", "week_pts", "week_claimed", "rerolls", "streak"]: old.erase(k)
	old.quests = [{"id": "play3", "p": 3, "done": true, "claimed": false}, {"id": "kills25", "p": 4, "done": false, "claimed": false}, {"id": "sweep", "p": 0, "done": false, "claimed": false}]
	old.quest_day = Save.today()
	old.coins = 100
	var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	Save.load_game()
	Save.refresh_daily()
	var cats: Array = Save.d.quests.map(func(q): return Save.quest_def(q.id).cat)
	_check("old save gets the new quests today", cats == ["gen", "unit", "hard"], cats)
	_check("old unclaimed quest paid out", int(Save.d.coins) == 160, Save.d.coins)
	_check("old save has a week", Save.d.week == Save.week_id() and int(Save.d.week_pts) == 0, Save.d.week)
	# a broken quest entry
	Save.d.quests = [{"id": "no_such_quest", "p": 0, "done": false, "claimed": false}]
	Save.save_game()
	Save.load_game()
	Save.refresh_daily()
	_check("unknown quest replaced", Save.d.quests.size() == 3, Save.d.quests.map(func(q): return q.id))

func _roster() -> void:
	for id in Critters.IDS: Save.d.units[id].unlocked = true
	var b = preload("res://scripts/battle.gd").new()
	for id in ["pyro", "witch", "cactus"]:
		Save.d.quests = [{"id": "u_" + id, "p": 0, "done": false, "claimed": false}]
		var miss := 0
		for k in 40:
			var r: Array = b._pick_roster()
			if not r.has(id) or r.size() != Battle.ROSTER_SIZE: miss += 1
		_check("quest fighter always in the roster: " + id, miss == 0, miss)
	b.free()

## Two matches against the bot with a simple autopilot and every quest open.
func _matches() -> void:
	Save.d.quests = []
	for t in Save.QUEST_POOL:
		Save.d.quests.append({"id": t.id, "p": 0, "done": false, "claimed": false})
	Engine.time_scale = 6.0
	for m in 2:
		main.go("battle", {"name": "Bot", "trophies": 0, "avatar": "golem", "frame": 0, "levels": {}, "skill": 0.5})
		var b = main.current
		while is_instance_valid(b) and not b.G.has("roster"):
			await get_tree().process_frame
		print("QUESTTEST match %d roster %s" % [m + 1, b.G.roster])
		var t0 := Time.get_ticks_msec()
		while is_instance_valid(b) and main.current == b and Time.get_ticks_msec() - t0 < 150000:
			if b._my_turn(): _autopick(b)
			# the frame loop caps time per frame, so run the fight here at full speed
			# (and age the effects the way the drawing layer would, so shells land)
			if b.G.phase == "battle" and not b.G.ended:
				for k in 90:
					b.step(1.0 / 60.0)
					for f in b.G.fx: f.t -= 1.0 / 60.0
					b.G.fx = b.G.fx.filter(func(e): return e.t > 0)
					if b.G.ended: break
			await get_tree().process_frame
		if is_instance_valid(b) and main.current == b:
			_check("match %d ended" % (m + 1), false, "timeout")
			continue
		print("QUESTTEST match %d over in %d ms, screen=%s" % [m + 1, Time.get_ticks_msec() - t0, main.current_name])
		await get_tree().create_timer(0.5).timeout
	Engine.time_scale = 1.0
	var moved := 0
	for q in Save.d.quests:
		var d := Save.quest_def(q.id)
		if int(q.p) > 0: moved += 1
		print("QUESTTEST progress %-12s %5d / %d" % [q.id, int(q.p), int(d.goal)])
	_check("matches moved quests", moved >= 8, moved)
	_check("play counted", int(Save.d.quests[0].p) == 2, Save.d.quests[0])

## Fuse when possible, otherwise the lane with the fewest of our cards.
func _autopick(b) -> void:
	var best := {}
	for i in b.G.pool.size():
		var c: Dictionary = b.G.pool[i]
		if c.taken != "": continue
		for li in 3:
			if not b.can_place("p", c, li): continue
			var v: float = 10.0 - b.G.lanes[li].p.size()
			if c.kind == "u" and b.G.lanes[li].p.any(func(u): return u.id == c.id): v += 20.0
			if c.kind == "t": v -= 5.0
			v += randf()
			if best.is_empty() or v > best.v: best = {"i": i, "li": li, "v": v}
	if best.is_empty(): return
	var card: Dictionary = b.G.pool[best.i]
	b.place("p", card, best.li)
	card.taken = "p"
	b.G.sel = -1
	b.G.turn += 1
	b._render_pool()
	b.next_turn()

## `-- questtest shots [en]`: home and quests screens with a mixed quest state.
func _shots() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Save.d.settings.lang = "en" if "en" in OS.get_cmdline_user_args() else "ru"
	for id in Critters.IDS: Save.d.units[id].unlocked = true
	Save.d.gems = 40
	Save.d.rerolls = 1
	Save.d.quests = [{"id": "rounds8", "p": 8, "done": true, "claimed": true},
		{"id": "u_paparazzi", "p": 11, "done": false, "claimed": false},
		{"id": "comeback", "p": 1, "done": true, "claimed": false}]
	Save.d.week_pts = 85
	Save.d.week_claimed = []
	main.go("home")
	await get_tree().create_timer(2.5).timeout
	await _shot("q1_home")
	main.go("quests")
	await get_tree().create_timer(2.0).timeout
	await _shot("q2_quests")
	var sc: ScrollContainer = main.current._scroller()
	sc.scroll_vertical = 2000
	await get_tree().create_timer(0.5).timeout
	await _shot("q3_quests_bottom")
	# claim the chest: the screen rebuilds and keeps its scroll
	var before := sc.scroll_vertical
	main.current._chest(0)
	Save.claim_week_chest(0)
	main.current._rebuild()
	await get_tree().create_timer(1.0).timeout
	var sc2: ScrollContainer = main.current._scroller()
	_check("scroll kept after a rebuild", absi(sc2.scroll_vertical - before) < 5, [before, sc2.scroll_vertical])
	await _shot("q4_chest_claimed")
	# swap the open quest (paid, 10 gems)
	var gems := int(Save.d.gems)
	var id_before: String = Save.d.quests[1].id
	main.current._swap_button(1).pressed.emit()
	await get_tree().create_timer(1.0).timeout
	_check("swap button works", Save.d.quests[1].id != id_before and int(Save.d.gems) == gems - Save.REROLL_GEMS, [Save.d.quests[1].id, Save.d.gems])
	main.current._scroller().scroll_vertical = 0
	await get_tree().create_timer(0.5).timeout
	await _shot("q5_swapped")
	print("QUESTTEST fails=", fails)

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)
	print("shot ", n)
