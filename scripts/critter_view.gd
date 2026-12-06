class_name CritterView
extends Node2D
## One character on screen: live ground shadow, team ring and glows, plus the
## posed body taken from the baked frame cache (see frames.gd).

@export var id := "golem"
@export var lv := 1
@export var side := "p"
@export var r := 24.0
@export var no_ring := false
@export var auto_time := true
var anim := "idle"
var p := 0.0
var t := 0.0
var P: Dictionary = {}
var _cv := Cv.new()
var _spr: FrameDraw

class FrameDraw extends Node2D:
	var view
	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		material = m
	func _draw() -> void:
		var v = view
		var c = Frames.get_combo(v.id, v.lv, v.r * v.bake_scale())
		var tex: Texture2D = Frames.texture(c)
		if tex == null:
			return
		var a: String = v.anim
		var idx: int = Frames.frame_index(c, a, v.p, v.t)
		if a == "fuse" and v.p < 0.5 and v.lv > 1:
			# first half of the fuse shows the previous level
			var c2 = Frames.get_combo(v.id, v.lv - 1, v.r * v.bake_scale())
			if Frames.texture(c2) != null:
				c = c2
				tex = Frames.texture(c)
		var cell: Vector2i = Frames.cell(c, a, idx)
		if cell.x < 0:
			return
		var k: float = v.r / c.r
		var dst := Rect2(-c.origin * k, Vector2(c.size) * k)
		draw_texture_rect_region(tex, dst, Rect2(Vector2(cell), Vector2(c.size)))

## Bake characters a little larger on high-DPI screens so they stay crisp.
func bake_scale() -> float:
	var s := absf(get_global_transform_with_canvas().get_scale().x)
	return clampf(s, 1.0, 1.5)

func _ready() -> void:
	_spr = FrameDraw.new()
	_spr.view = self
	add_child(_spr)
	refresh()

func set_anim(a: String, prog: float = 0.0) -> void:
	anim = a
	p = prog

func refresh() -> void:
	if anim == "death" and p >= 1.0:
		visible = false
		return
	visible = true
	P = Critters.pose(anim, p, t, id)
	_spr.scale.x = -1.0 if side == "b" else 1.0
	var a: float = P.alpha
	_spr.modulate = Color(a, a, a, a)
	queue_redraw()
	_spr.queue_redraw()

func _process(delta: float) -> void:
	if auto_time:
		t += delta
		refresh()

func _draw() -> void:
	if P.is_empty():
		return
	_cv.bind(self)
	var f := -1.0 if side == "b" else 1.0
	var gs := 1.0 - minf(0.5, -P.oy * 0.6)
	var al: float = P.alpha
	_cv.alpha = al
	_cv.begin(); _cv.oval_path(P.ox * r * f, r * 1.02, r * 1.05 * gs * P.sx, r * 0.26 * gs); _cv.fill(Color(0, 0, 0, 0.28))
	if not no_ring:
		_cv.begin(); _cv.oval_path(P.ox * r * f, r * 1.02, r * 1.05 * gs, r * 0.26 * gs)
		_cv.stroke(Color("#ff4d6a") if side == "b" else Color("#3aa8ff"), maxf(2.0, r * 0.13))
	if P.glowA > 0:
		_cv.glow(0, 0, r * 2.2, Color(1, 0.84, 0.35, 0.95), P.glowA * 0.8)
	if lv == 3 and anim != "death":
		_cv.glow(0, -0.1 * r, r * 1.7, Color(1, 0.84, 0.35, 0.6), 0.35 + 0.12 * sin(t * 3.0))
