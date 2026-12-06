extends Node
## Renders the launcher icons: godot --path . res://tools/make_icon.tscn
var vp_fg: SubViewport
var vp_bg: SubViewport
func _ready() -> void:
	Frames.max_r = 160
	vp_fg = _vp(true)
	var v := CritterView.new()
	v.id = "golem"; v.lv = 3; v.r = 118; v.no_ring = true; v.auto_time = false; v.t = 1.0
	v.position = Vector2(206, 250)
	vp_fg.add_child(v)
	var f := CritterView.new()
	f.id = "frog"; f.lv = 3; f.r = 0.1; f.visible = false
	vp_fg.add_child(f)
	vp_bg = _vp(false)
	var bg := preload("res://scripts/bg.gd").new()
	bg.size = Vector2(432, 432)
	vp_bg.add_child(bg)
	await get_tree().create_timer(3.0).timeout
	v.refresh()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var fg := vp_fg.get_texture().get_image()
	var bgi := vp_bg.get_texture().get_image()
	fg.save_png("res://icon_fg.png")
	bgi.save_png("res://icon_bg.png")
	var comp := bgi.duplicate()
	comp.convert(Image.FORMAT_RGBA8)
	fg.convert(Image.FORMAT_RGBA8)
	comp.blend_rect(fg, Rect2i(0, 0, 432, 432), Vector2i.ZERO)
	comp.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	comp.save_png("res://icon.png")
	print("icons saved")
	get_tree().quit()
func _vp(transparent: bool) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(432, 432)
	vp.transparent_bg = transparent
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	return vp
