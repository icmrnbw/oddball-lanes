extends Node
## Dev tool: renders the baked idle and walk loops of fighters frame by frame,
## with the same times the frame cache bakes, so the loops can be checked.
## Run: godot --path . -- animstrip [id,id,...] [r]   (add as autoload after Sfx)
## Saves /tmp/anim/<id>.png: rows L1-L3 idle (16 frames), then L1-L3 walk.
const FR := preload("res://scripts/frames.gd")
var R := 60.0
var CW := 204
var CH := 180

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not "animstrip" in args:
		queue_free(); return
	var ids: Array = ["courier", "hacker", "coach", "lineman"]
	for a in args:
		if a.contains(","): ids = Array(a.split(","))
		elif a.is_valid_float():
			R = float(a); CW = int(R * 3.4); CH = int(R * 3.0)
	_run.call_deferred(ids)

func _run(ids: Array) -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/anim")
	var n_idle: int = FR.ANIMS.idle.n
	var n_walk: int = FR.ANIMS.walk.n
	for id in ids:
		var vp := SubViewport.new()
		vp.size = Vector2i(CW * n_idle, CH * 6)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.transparent_bg = false
		add_child(vp)
		var bg := ColorRect.new()
		bg.color = Color("#8a5a3a")
		bg.size = Vector2(vp.size)
		vp.add_child(bg)
		var L: float = FR.WALK_LOOP.get(id, 0.6)
		for row in 6:
			var lv := row % 3 + 1
			var anim := "idle" if row < 3 else "walk"
			var n := n_idle if anim == "idle" else n_walk
			for i in n:
				var t := 1.0 + i * (2.0 if anim == "idle" else L) / n
				var cell = FR.BakeCell.new()
				cell.setup(id, lv, R, anim, 0.0, t)
				cell.position = Vector2(i * CW + CW * 0.58, row * CH + CH * 0.6)
				vp.add_child(cell)
				cell.draw_now()
			var lb := Label.new()
			lb.text = "%s L%d %s" % [id, lv, anim]
			lb.position = Vector2(4, row * CH + 2)
			lb.add_theme_font_size_override("font_size", 13)
			vp.add_child(lb)
		for f in 6: await get_tree().process_frame
		var img := vp.get_texture().get_image()
		img.save_png("/tmp/anim/%s.png" % id)
		print("ANIM saved /tmp/anim/%s.png walk=%.2f" % [id, L])
		vp.queue_free()
	get_tree().quit()
