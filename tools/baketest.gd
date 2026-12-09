extends Node
func _ready() -> void:
	if not "baketest" in OS.get_cmdline_user_args():
		queue_free(); return
	_run()
func _run() -> void:
	await get_tree().create_timer(2.0).timeout
	# let startup bakes finish
	while not (Frames._queue.is_empty() and Frames._queue_lo.is_empty()):
		await get_tree().process_frame
	for r in [33.0, 56.0]:
		var c = Frames.get_combo("frog", 1, r); Frames.want(c)
		var frames := 0
		var t0 := Time.get_ticks_msec()
		var worst := 0
		var last := Time.get_ticks_msec()
		while not (Frames._queue.is_empty() and Frames._queue_lo.is_empty()):
			await get_tree().process_frame
			var now := Time.get_ticks_msec()
			worst = maxi(worst, now - last); last = now
			frames += 1
		print("BAKETEST r=", r, " frames=", frames, " ms=", Time.get_ticks_msec() - t0, " worst=", worst)
	var t1 := Time.get_ticks_msec()
	for i in 60: await get_tree().process_frame
	print("BAKETEST idle 60 frames ms=", Time.get_ticks_msec() - t1)
	get_tree().quit()
