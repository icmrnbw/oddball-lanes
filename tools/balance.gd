extends Node
## Dev tool: `godot -- balance [n]` fights random lanes with no rendering and
## prints each fighter's lane win rate, plus a 1v1 matrix at Lv2.
## Add as an autoload after Sfx while using it.
const DT := 1.0 / 60.0
var _tout := [false, false, false]

func _ready() -> void:
	if not "balance" in OS.get_cmdline_user_args():
		queue_free(); return
	_run.call_deferred()

func _run() -> void:
	Save.d.tutorial = false
	for id in Critters.IDS:
		Save.d.units[id].level = 1
		Save.d.units[id].unlocked = true
	await get_tree().create_timer(0.5).timeout
	var main = get_tree().current_scene
	main.go("battle", {"name": "Sim", "trophies": 0, "avatar": "golem", "frame": 0, "levels": {}, "skill": 0.5})
	await get_tree().create_timer(1.0).timeout
	var b = main.current
	b._gen += 1
	var n := 300
	var duel := true
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int(): n = int(a)
		if a == "noduel": duel = false
	var ids: Array = Critters.IDS.duplicate()
	if "old" in OS.get_cmdline_user_args(): ids = ids.slice(0, 8)
	var stall := {}
	var stat := {}
	for id in ids: stat[id] = [0.0, 0]
	var t0 := Time.get_ticks_msec()
	var timeouts := 0
	var tsum := 0.0
	# quest events (player side) per lane the fighter fought in
	var qtot := {}
	var app := {}
	for g in n:
		for li in 3:
			var k := 1 + randi() % 3
			for side in ["p", "b"]:
				var arr := []
				var used := {}
				while arr.size() < k:
					var id: String = ids[randi() % ids.size()]
					if used.has(id): continue
					used[id] = true
					var r := randf()
					arr.append({"id": id, "lv": 1 if r < 0.6 else (2 if r < 0.9 else 3)})
				b.G.lanes[li][side] = arr
			b.G.lanes[li].buf = {"p": {"sh": 0.0, "ha": 0.0}, "b": {"sh": 0.0, "ha": 0.0}}
		b.G.stats.q = {}
		var res: Array = _fight(b)
		for k in b.G.stats.q: qtot[k] = qtot.get(k, 0.0) + b.G.stats.q[k]
		for li in 3:
			for u in b.G.lanes[li].p: app[u.id] = app.get(u.id, 0) + 1
		if b.G.t > 30.0: timeouts += 1
		tsum += b.G.t
		for li in 3:
			if _tout[li]:
				var key := ",".join(b.G.lanes[li].p.map(func(u): return u.id)) + " v " + ",".join(b.G.lanes[li].b.map(func(u): return u.id))
				stall[key] = stall.get(key, 0) + 1
			for side in ["p", "b"]:
				var sc := 0.5 if res[li] == "d" else (1.0 if res[li] == side else 0.0)
				for u in b.G.lanes[li][side]:
					stat[u.id][0] += sc; stat[u.id][1] += 1
		if g % 40 == 39:
			b.G.phase = "over"
			await get_tree().process_frame
	var rows := []
	for id in ids: rows.append([id, stat[id][0] / maxf(1.0, stat[id][1]), stat[id][1]])
	rows.sort_custom(func(x, y): return x[1] > y[1])
	print("BALANCE lanes: %d battles in %d ms, avg %.1f s, timeouts %d" % [n, Time.get_ticks_msec() - t0, tsum / n, timeouts])
	for r in rows: print("BALANCE %-10s %5.1f%%  (%d)" % [r[0], r[1] * 100.0, r[2]])
	var sk := stall.keys()
	sk.sort_custom(func(x, y): return stall[x] > stall[y])
	var cnt := {}
	for k in sk:
		for part in k.replace(" v ", ",").split(","):
			cnt[part] = cnt.get(part, 0) + stall[k]
	print("STALL lanes=", sk.size(), " by id=", cnt)
	for t in Save.QUEST_POOL:
		if not t.has("unit") or not app.has(t.unit): continue
		var per: float = qtot.get(t.get("ev", t.id), 0.0) / float(app[t.unit])
		print("QRATE %-10s %-12s %7.2f per lane  -> 7 lanes: %6.1f  (goal %d)" % [t.unit, t.ev, per, per * 7.0, t.goal])
	for k in sk.slice(0, 25): print("STALL ", stall[k], "  ", k)
	if duel:
		var line := "DUEL      "
		for y in ids: line += " %4s" % y.substr(0, 4)
		print(line)
		for x in ids:
			var row := "DUEL %-5s" % x.substr(0, 5)
			var tot := 0.0
			for y in ids:
				if x == y:
					row += "    -"; continue
				var sc := 0.0
				for rep in 4:
					var sx := "p" if rep % 2 == 0 else "b"
					var sy := "b" if sx == "p" else "p"
					for li in 3:
						b.G.lanes[li].p = []; b.G.lanes[li].b = []
						b.G.lanes[li].buf = {"p": {"sh": 0.0, "ha": 0.0}, "b": {"sh": 0.0, "ha": 0.0}}
					b.G.lanes[1][sx] = [{"id": x, "lv": 2}]
					b.G.lanes[1][sy] = [{"id": y, "lv": 2}]
					var res: Array = _fight(b)
					sc += 0.5 if res[1] == "d" else (1.0 if res[1] == sx else 0.0)
				row += " %4d" % int(sc / 4.0 * 100.0)
				tot += sc / 4.0
			row += "  | %d%%" % int(tot / (ids.size() - 1) * 100.0)
			print(row)
			b.G.phase = "over"
			await get_tree().process_frame
	get_tree().quit()

func _fight(b) -> Array:
	b.G.fx = []
	b.G.result = [null, null, null]
	b.start_battle()
	b.G.ended = true
	var steps := 0
	_tout = [false, false, false]
	while steps < 60 * 31:
		var before: Array = b.G.result.duplicate()
		b.step(DT)
		if b.G.t > 30.0:
			for li in 3:
				if before[li] == null and b.G.result[li] != null: _tout[li] = true
		for f in b.G.fx: f.t -= DT
		b.G.fx = b.G.fx.filter(func(e): return e.t > 0)
		steps += 1
		if b.G.result.all(func(r): return r != null): break
	return b.G.result.duplicate()
