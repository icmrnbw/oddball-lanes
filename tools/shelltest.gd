extends Node
## Dev test: `godot -- shelltest [fps]` counts how many Punk and Gramps shells land
## in the real frame loop at 1x and 2x speed (every shell must land).
func _ready() -> void:
	if not "shelltest" in OS.get_cmdline_user_args():
		queue_free(); return
	_run.call_deferred()
func _run() -> void:
	Save.d.tutorial = false
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int(): Engine.max_fps = int(a)
	await get_tree().create_timer(0.5).timeout
	var main = get_tree().current_scene
	for sp in [1, 2]:
		main.go("battle", {"name": "Sim", "trophies": 0, "levels": {}, "skill": 0.5})
		await get_tree().create_timer(0.6).timeout
		var b = main.current
		b._gen += 1
		for li in 3:
			b.G.lanes[li].p = [{"id": "tort", "lv": 1}]
			b.G.lanes[li].b = [{"id": "cactus", "lv": 3}]
			b.G.lanes[li].buf.b.sh = 20.0
		b.G.speed = sp
		b.start_battle()
		var fired := 0
		var last := {}
		for n in 420:
			await get_tree().process_frame
			for u in b.G.units:
				if u.id == "tort" and u.lastAtk > 0.0 and u.lastAtk != last.get(u.uid, -1.0):
					last[u.uid] = u.lastAtk
					fired += 1
		var air: int = b.G.shells.size()
		var hits := int(b.G.stats.q.get("splash", 0))
		print("SHELLTEST speed=%d t=%.1f fired=%d in_air=%d hits=%d %s" % [sp, b.G.t, fired, air, hits, "ok" if hits >= fired - air and fired > 0 else "FAIL"])
	get_tree().quit()
