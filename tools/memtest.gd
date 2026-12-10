extends Node
## Dev test: `godot -- memtest` bakes a few characters fully and prints the
## video memory the frame cache takes.
func _ready() -> void:
	if not "memtest" in OS.get_cmdline_user_args():
		queue_free(); return
	_run()
func _mem() -> String:
	return "video %.1f MB, textures %.1f MB, frames %.1f MB" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Frames.memory() / 1048576.0]
func _run() -> void:
	await get_tree().create_timer(1.5).timeout
	print("MEM start ", _mem())
	var ids: Array = Critters.IDS.duplicate()
	var t0 := Time.get_ticks_msec()
	var worst := 0
	var last := Time.get_ticks_msec()
	for k in ids.size():
		var c = Frames.get_combo(ids[k], 3, 50)
		Frames.want(c)
		while not Frames.is_ready(c):
			await get_tree().process_frame
			var now := Time.get_ticks_msec()
			worst = maxi(worst, now - last)
			last = now
		print("MEM after ", k + 1, " lv3 combos @50: ", _mem())
	print("MEM bake time ", Time.get_ticks_msec() - t0, " ms, worst frame ", worst, " ms")
	get_tree().quit(0)
