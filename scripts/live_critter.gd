class_name LiveCritter
extends Node2D
## A single character drawn live (not from the frame cache), for big close-ups
## such as the fighter viewer. Costs a few ms per frame, so use one at a time.

const STICKER := preload("res://shaders/sticker.gdshader")

var id := "golem"
var lv := 1
var r := 90.0
var anim := "idle"      # idle, walk, attack, hit, death, fuse
var t := 0.0
var p := 0.0
var P: Dictionary = {}
var _clock := 0.0
var _group: CanvasGroup
var _mat: ShaderMaterial
var _body: Body
var _over: Over
var _cv := Cv.new()

class Body extends Node2D:
	var owner_view
	var cv := Cv.new()
	func _draw() -> void:
		var v = owner_view
		var P: Dictionary = v.P
		if P.is_empty(): return
		var r: float = v.r
		cv.bind(self)
		cv.px = 1.0
		Critters.LW = maxf(1.4, r * 0.085)
		var full: bool = v.anim == "hit" or v.anim == "death" or v.anim == "fuse"
		var k := 1.0 if full else 0.28
		P.lean = P.rot * (1.0 - k) * 0.9
		P.by = maxf(-0.04, (1.0 - P.sy) * (1.0 - k) * 0.6)
		cv.translate(P.ox * r, P.oy * r + r)
		cv.rotate(P.rot * k)
		cv.scale(1.0 + (P.sx - 1.0) * k, 1.0 + (P.sy - 1.0) * k)
		cv.translate(0, -r)
		Critters.draw_body(cv, v.id, r, P)

class Over extends Node2D:
	var owner_view
	var cv := Cv.new()
	func _draw() -> void:
		var v = owner_view
		if v.anim == "idle" or v.anim == "walk": return
		cv.bind(self)
		Critters.fx(cv, v.id, v.lv, v.anim, v.p, v.t, 0, 0, v.r, "p")

func _ready() -> void:
	_group = CanvasGroup.new()
	_mat = ShaderMaterial.new()
	_mat.shader = STICKER
	_group.material = _mat
	add_child(_group)
	_body = Body.new()
	_body.owner_view = self
	_group.add_child(_body)
	_over = Over.new()
	_over.owner_view = self
	add_child(_over)
	_apply()

func set_anim(a: String) -> void:
	anim = a
	_clock = 0.0

## Length of one play of an animation, plus a short pause before it repeats.
func _cycle() -> float:
	match anim:
		"idle": return 2.0
		"walk": return Frames.walk_loop(id) * 2.0
		"death": return Critters.DUR.death + 0.9
		_: return Critters.DUR.get(anim, 0.9) + 0.5

func _process(delta: float) -> void:
	_clock += delta
	t += delta
	_apply()

func _apply() -> void:
	var dur: float = Critters.DUR.get(anim, 1.0)
	var c := fposmod(_clock, _cycle())
	p = clampf(c / dur, 0.0, 1.0) if anim != "idle" and anim != "walk" else 0.0
	P = Critters.pose(anim, p, t, id)
	P.lv = lv - 1 if (anim == "fuse" and p < 0.5 and lv > 1) else lv
	var w := maxf(1.5, r * 0.1)
	_group.fit_margin = w * 3.0 + 3.0
	_group.clear_margin = w * 3.0 + 3.0
	_mat.set_shader_parameter("edge", w)
	var fl := 0.0
	if P.hurt > 0.0:
		fl = (0.25 + 0.4 * P.hurt * (1.0 - p)) if anim == "death" else P.hurt * 0.75
	_mat.set_shader_parameter("flash", fl)
	var a: float = P.alpha
	_group.modulate = Color(1, 1, 1, a)
	_body.queue_redraw()
	_over.queue_redraw()
	queue_redraw()

func _draw() -> void:
	if P.is_empty(): return
	_cv.bind(self)
	var gs := 1.0 - minf(0.5, -P.oy * 0.6)
	_cv.alpha = P.alpha
	_cv.begin(); _cv.oval_path(P.ox * r, r * 1.02, r * 1.05 * gs * P.sx, r * 0.26 * gs); _cv.fill(Color(0, 0, 0, 0.28))
	_cv.begin(); _cv.oval_path(P.ox * r, r * 1.02, r * 1.05 * gs, r * 0.26 * gs)
	_cv.stroke(Color("#3aa8ff"), maxf(2.0, r * 0.13))
	if P.glowA > 0:
		_cv.glow(0, 0, r * 2.2, Color(1, 0.84, 0.35, 0.95), P.glowA * 0.8)
	if lv == 3 and anim != "death":
		_cv.glow(0, -0.1 * r, r * 1.7, Color(1, 0.84, 0.35, 0.6), 0.35 + 0.12 * sin(t * 3.0))
