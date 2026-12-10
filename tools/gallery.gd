extends Node
## Dev tool: renders fighters at Lv1-3 in several poses into PNGs.
## Run: godot --path . -- gallery [id,id,...]   (add as autoload after Sfx)
const FR := preload("res://scripts/frames.gd")
const R := 60.0
const CW := 210
const CH := 190

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not "gallery" in args:
		queue_free(); return
	var ids: Array = ["courier", "biker", "hacker", "coach", "paparazzi", "lineman", "pyro", "drone"]
	for a in args:
		if a.contains(","): ids = Array(a.split(","))
	_run.call_deferred(ids)

func _cells() -> Array:
	return [[1, "idle", 0.0, 1.0], [2, "idle", 0.0, 1.0], [3, "idle", 0.0, 1.0], [3, "walk", 0.0, 1.15],
		[2, "attack", 0.3, 1.0], [2, "attack", 0.47, 1.0], [3, "attack", 0.62, 1.0], [1, "hit", 0.12, 1.0]]

func _run(ids: Array) -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/gal")
	var pair := 0
	var i := 0
	while i < ids.size():
		var chunk := ids.slice(i, i + 2)
		var vp := SubViewport.new()
		vp.size = Vector2i(CW * 4, CH * 2 * chunk.size())
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.transparent_bg = false
		add_child(vp)
		var bg := ColorRect.new()
		bg.color = Color("#8a5a3a")
		bg.size = Vector2(vp.size)
		vp.add_child(bg)
		for ci in chunk.size():
			var id: String = chunk[ci]
			var cells := _cells()
			for k in cells.size():
				var cd: Array = cells[k]
				var cell = FR.BakeCell.new()
				cell.setup(id, cd[0], R, cd[1], cd[2], cd[3])
				cell.position = Vector2((k % 4) * CW + CW * 0.5, (ci * 2 + k / 4) * CH + CH * 0.62)
				vp.add_child(cell)
				cell.draw_now()
				var lb := Label.new()
				lb.text = "%s L%d %s %.2f" % [id, cd[0], cd[1], cd[2]]
				lb.position = Vector2((k % 4) * CW + 4, (ci * 2 + k / 4) * CH + 2)
				lb.add_theme_font_size_override("font_size", 12)
				vp.add_child(lb)
		for f in 6: await get_tree().process_frame
		var img := vp.get_texture().get_image()
		img.save_png("/tmp/gal/g%d.png" % pair)
		print("GALLERY saved /tmp/gal/g%d.png %s" % [pair, str(chunk)])
		vp.queue_free()
		pair += 1
		i += 2
	get_tree().quit()
