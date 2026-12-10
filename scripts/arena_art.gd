class_name ArenaArt
extends RefCounted
## Floors of the 13 arenas. A floor is drawn once per size into a texture
## (see bake()), and a few animated touches (lamps, neon, LEDs, flashes) are
## drawn every frame on top by draw_ambient(). Everything lies flat on the
## ground and stays low in contrast, so the fighters remain easy to read.
## Design space: 360 units wide (three 120-unit lanes), hh = 360 * h / w tall.

const RED := Color(1, 0.3, 0.42)
const BLUE := Color(0.23, 0.66, 1)
const CREAM := Color(1, 0.965, 0.89)
const GOLD := Color(0.96, 0.76, 0.3)

# =====================================================================
# entry points
# =====================================================================
## The whole floor of arena i over a w x h rect. card: menu version (no team
## tints, no centre line).
static func draw_floor(c: Cv, i: int, w: float, h: float, card := false) -> void:
	if w <= 1.0 or h <= 1.0: return
	var k := w / 360.0
	var hh := h / k
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (i + 3)
	c.save()
	c.scale(k, k)
	# a short strip (road banners) shows the middle of a taller floor, so
	# the pieces keep their shapes
	if card and hh < 240.0:
		c.translate(0, (hh - 300.0) / 2.0)
		hh = 300.0
	match i:
		0: _garage(c, hh, rng)
		1: _school(c, hh, rng)
		2: _market(c, hh, rng)
		3: _junkyard(c, hh, rng)
		4: _lab(c, hh, rng)
		5: _rooftop(c, hh, rng)
		6: _bar(c, hh, rng)
		7: _carpet(c, hh, rng)
		8: _substation(c, hh, rng)
		9: _gym(c, hh, rng)
		10: _servers(c, hh, rng)
		11: _festival(c, hh, rng)
		_: _legends(c, hh, rng)
	if not card:
		_rect(c, 0, 0, 360, hh * 0.24, Color(RED, 0.12))
		_rect(c, 0, hh * 0.76, 360, hh * 0.24, Color(BLUE, 0.12))
		_seg(c, 0, hh / 2, 360, hh / 2, Color(CREAM, 0.3), 1.1)
	c.restore()

## Animated touches for arena i at time t (seconds), drawn over the floor.
static func draw_ambient(c: Cv, i: int, w: float, h: float, t: float) -> void:
	if w <= 1.0 or h <= 1.0: return
	var k := w / 360.0
	var hh := h / k
	c.save()
	c.scale(k, k)
	match i:
		2: _market_amb(c, hh, t)
		4: _lab_amb(c, hh, t)
		5: _rooftop_amb(c, hh, t)
		7: _carpet_amb(c, hh, t)
		8: _substation_amb(c, hh, t)
		10: _servers_amb(c, hh, t)
		11: _festival_amb(c, hh, t)
		12: _legends_amb(c, hh, t)
	c.restore()

## Plain look while the baked floor is not ready yet.
static func draw_fallback(ci: CanvasItem, i: int, w: float, h: float) -> void:
	var felt := Color(Save.ARENAS[clampi(i, 0, Save.ARENAS.size() - 1)].felt)
	ci.draw_rect(Rect2(0, 0, w, h), felt.darkened(0.12))
	for li in 3:
		ci.draw_rect(Rect2(li * w / 3.0 + 4, 6, w / 3.0 - 8, h - 12), felt.lightened(0.08) if li % 2 == 1 else felt)

# =====================================================================
# baking: floors are drawn once into textures, kept in a small cache
# =====================================================================
static var _cache := {}       # key -> [ImageTexture, bytes, last use]
static var _use := 0
static var _baker: Baker
## Board size and pixel scale of the last match, so the search screen can bake
## the next board before the match starts.
static var last_board := Vector2.ZERO
static var last_scale := 1.0
const CACHE_BYTES := 40 * 1048576

## Calls done(texture) once the floor of arena i at size (canvas units) is
## baked; at once when it is cached. scale: physical pixels per unit.
static func bake(host: Node, i: int, size: Vector2, scale: float, card: bool, done: Callable) -> void:
	var px := Vector2i(maxi(8, ceili(size.x * scale)), maxi(8, ceili(size.y * scale)))
	var key := "%d|%d|%d|%s" % [i, px.x, px.y, card]
	_use += 1
	if _cache.has(key):
		_cache[key][2] = _use
		done.call(_cache[key][0])
		return
	if _baker == null or not is_instance_valid(_baker):
		_baker = Baker.new()
		host.get_tree().root.add_child.call_deferred(_baker)
	_baker.jobs.append({"key": key, "i": i, "px": px, "card": card, "done": done, "who": host})

## Physical pixels per canvas unit for a node (the window's stretch included).
static func pixel_scale(n: CanvasItem) -> float:
	var s := n.get_viewport().get_final_transform().get_scale().x * n.get_global_transform_with_canvas().get_scale().x
	return clampf(s, 0.5, 4.0)

static func _store(key: String, tex: Texture2D, bytes: int) -> void:
	_use += 1
	_cache[key] = [tex, bytes, _use]
	var total := 0
	for k in _cache: total += int(_cache[k][1])
	while total > CACHE_BYTES and _cache.size() > 1:
		var old := ""
		for k in _cache:
			if k != key and (old == "" or _cache[k][2] < _cache[old][2]): old = k
		if old == "": break
		total -= int(_cache[old][1])
		_cache.erase(old)

class Baker extends Node:
	var jobs: Array = []
	var live: Array = []          # [job, viewport, frames left]
	const AT_ONCE := 3
	func _process(_d: float) -> void:
		for e in live.duplicate():
			e[2] -= 1
			if e[2] > 0: continue
			live.erase(e)
			var vp: SubViewport = e[1]
			var img := vp.get_texture().get_image()
			vp.queue_free()
			var tex := ImageTexture.create_from_image(img)
			ArenaArt._store(e[0].key, tex, img.get_data_size())
			_finish(e[0], tex)
		while live.size() < AT_ONCE and not jobs.is_empty():
			var job: Dictionary = jobs.pop_front()
			if ArenaArt._cache.has(job.key):
				_finish(job, ArenaArt._cache[job.key][0])
				continue
			if live.any(func(e): return e[0].key == job.key):
				jobs.append(job)
				break
			var vp := SubViewport.new()
			vp.size = job.px
			vp.disable_3d = true
			vp.transparent_bg = false
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			var d := Drawer.new()
			d.i = job.i; d.w = job.px.x; d.h = job.px.y; d.card = job.card
			vp.add_child(d)
			add_child(vp)
			live.append([job, vp, 3])
	func _finish(job: Dictionary, tex: Texture2D) -> void:
		# waiting jobs for the same floor share the texture
		for j in jobs.duplicate():
			if j.key == job.key:
				jobs.erase(j)
				if is_instance_valid(j.who): j.done.call(tex)
		if is_instance_valid(job.who): job.done.call(tex)

class Drawer extends Node2D:
	var i := 0
	var w := 0.0
	var h := 0.0
	var card := false
	func _draw() -> void:
		ArenaArt.draw_floor(Cv.new(self), i, w, h, card)

## A card with the arena's floor behind content (menus: home, road, search).
static func panel(idx: int, content: Control, dim := 0.3, mx := 14, my := 10, dim_bottom := -1.0, live := true) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UI.box(Color(Save.ARENAS[idx].felt), 20, 3, 8)
	sb.content_margin_left = 3; sb.content_margin_right = 3; sb.content_margin_top = 3; sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	var v := View.new()
	v.idx = idx
	v.dim = dim
	v.dim_bottom = dim_bottom
	v.live = live
	v.radius = 17
	p.add_child(v)
	p.add_child(UI.margin(content, mx, my, mx, my))
	return p

## A menu picture of an arena: baked floor with rounded corners, optional dim
## for text on top, and live touches.
class View extends Control:
	var idx := 0
	var dim := 0.0
	var dim_bottom := -1.0   # >= 0: the dim fades to this at the bottom
	var radius := 16.0
	var live := true
	var tex: Texture2D
	var _t := 0.0
	var _amb: Control
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		set_process(live)
		resized.connect(_request)
		if live:
			_amb = Control.new()
			_amb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_amb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_amb.draw.connect(_draw_amb)
			add_child(_amb)
		_request()
	func _request() -> void:
		if size.x < 8 or size.y < 8: return
		var want := size
		ArenaArt.bake(self, idx, want, ArenaArt.pixel_scale(self), true, func(t):
			if is_instance_valid(self) and want == size:
				tex = t
				queue_redraw())
	func _process(d: float) -> void:
		if _amb != null and is_visible_in_tree():
			_t += d
			_amb.queue_redraw()
	func _draw() -> void:
		var pts := _round_rect(Rect2(Vector2.ZERO, size), radius)
		if tex == null:
			draw_colored_polygon(pts, Color(Save.ARENAS[idx].felt))
		else:
			var uvs := PackedVector2Array()
			for p in pts: uvs.append(p / size)
			draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, tex)
		if dim_bottom >= 0.0:
			var cols := PackedColorArray()
			for p in pts: cols.append(Color(0.05, 0.02, 0.04, lerpf(dim, dim_bottom, p.y / size.y)))
			draw_polygon(pts, cols)
		elif dim > 0.0:
			draw_colored_polygon(pts, Color(0.05, 0.02, 0.04, dim))
	func _draw_amb() -> void:
		if tex == null: return
		ArenaArt.draw_ambient(Cv.new(_amb), idx, size.x, size.y, _t)
	static func _round_rect(r: Rect2, rad: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
		var cs := [Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad),
			Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad)]
		for q in 4:
			for s in 7:
				var a := -PI / 2 + q * PI / 2 + s * (PI / 2) / 6.0
				out.append(cs[q] + Vector2(cos(a), sin(a)) * rad)
		return out

# =====================================================================
# drawing helpers (design units)
# =====================================================================
static func _rect(c: Cv, x: float, y: float, w: float, h: float, col: Color) -> void:
	c.begin(); c.rect(x, y, w, h); c.fill(col)

static func _rrect(c: Cv, x: float, y: float, w: float, h: float, r: float, col: Color) -> void:
	c.begin(); c.round_rect(x, y, w, h, r); c.fill(col)

static func _dot(c: Cv, x: float, y: float, r: float, col: Color) -> void:
	c.begin(); c.circle(x, y, r); c.fill(col)

static func _ring(c: Cv, x: float, y: float, r: float, col: Color, w: float) -> void:
	c.begin(); c.circle(x, y, r); c.stroke(col, w)

static func _seg(c: Cv, x0: float, y0: float, x1: float, y1: float, col: Color, w: float) -> void:
	c.begin(); c.move(x0, y0); c.line_to(x1, y1); c.stroke(col, w)

static func _dashed(c: Cv, x0: float, y0: float, x1: float, y1: float, col: Color, w: float, dash: float, gap: float) -> void:
	var a := Vector2(x0, y0)
	var b := Vector2(x1, y1)
	var L := a.distance_to(b)
	if L <= 0.0: return
	var d := (b - a) / L
	var s := 0.0
	c.begin()
	while s < L:
		var e := minf(L, s + dash)
		c.move(a.x + d.x * s, a.y + d.y * s)
		c.line_to(a.x + d.x * e, a.y + d.y * e)
		s += dash + gap
	c.stroke(col, w)

static func _lanes(c: Cv, hh: float, a: Color, b: Color, inset := 2.0) -> void:
	for li in 3:
		_rect(c, li * 120 + inset, 3, 120 - inset * 2, hh - 6, b if li == 1 else a)

static func _speckle(c: Cv, rng: RandomNumberGenerator, per100: int, hh: float, light: Color, dark: Color, r0 := 0.5, r1 := 1.3) -> void:
	for j in int(per100 * hh / 100.0):
		_dot(c, rng.randf_range(3, 357), rng.randf_range(4, hh - 4), rng.randf_range(r0, r1), light if rng.randf() < 0.5 else dark)

static func _blob(c: Cv, rng: RandomNumberGenerator, x: float, y: float, rx: float, ry: float, col: Color) -> void:
	c.begin()
	for j in 16:
		var a := TAU * j / 16.0
		var q := rng.randf_range(0.74, 1.12)
		if j == 0: c.move(x + cos(a) * rx * q, y + sin(a) * ry * q)
		else: c.line_to(x + cos(a) * rx * q, y + sin(a) * ry * q)
	c.close()
	c.fill(col)

static func _star(c: Cv, x: float, y: float, R: float, r: float, n: int, rot: float, col: Color, w := 0.0) -> void:
	c.begin()
	for j in n * 2:
		var a := rot - PI / 2 + PI * j / n
		var rr := R if j % 2 == 0 else r
		if j == 0: c.move(x + cos(a) * rr, y + sin(a) * rr)
		else: c.line_to(x + cos(a) * rr, y + sin(a) * rr)
	c.close()
	if w > 0.0: c.stroke(col, w)
	else: c.fill(col)

## Diagonal hazard stripes inside a rect.
static func _stripes(c: Cv, x: float, y: float, w: float, h: float, a: Color, b: Color, step := 9.0) -> void:
	_rect(c, x, y, w, h, b)
	c.save()
	c.begin(); c.rect(x, y, w, h); c.clip()
	var big := maxf(w, h)
	var s := x - big
	while s < x + w + big:
		c.begin()
		if w >= h:
			c.move(s, y + h); c.line_to(s + step * 0.5, y + h); c.line_to(s + step * 0.5 + h, y); c.line_to(s + h, y)
		else:
			c.move(x, s); c.line_to(x, s + step * 0.5); c.line_to(x + w, s + step * 0.5 + w); c.line_to(x + w, s + w)
		c.close()
		c.fill(a)
		s += step
	c.restore()

static func _hex(c: Cv, x: float, y: float, r: float, col: Color) -> void:
	c.begin()
	for j in 6:
		var a := TAU * j / 6.0 + 0.3
		if j == 0: c.move(x + cos(a) * r, y + sin(a) * r)
		else: c.line_to(x + cos(a) * r, y + sin(a) * r)
	c.close()
	c.fill(col)
	_dot(c, x, y, r * 0.42, Color(0, 0, 0, col.a * 0.7))

static func _gear(c: Cv, x: float, y: float, r: float, teeth: int, rot: float, col: Color) -> void:
	c.begin()
	var n := teeth * 4
	for j in n:
		var a := rot + TAU * j / n
		var rr := r if (j % 4 == 1 or j % 4 == 2) else r * 0.76
		if j == 0: c.move(x + cos(a) * rr, y + sin(a) * rr)
		else: c.line_to(x + cos(a) * rr, y + sin(a) * rr)
	c.close()
	c.fill(col)
	_dot(c, x, y, r * 0.3, Color(0, 0, 0, col.a * 0.8))

## Rangoli-like flower rosette.
static func _rosette(c: Cv, x: float, y: float, r: float, cols: Array) -> void:
	_dot(c, x, y, r * 0.98, Color(cols[0], 0.16))
	for j in 8:
		var a := TAU * j / 8.0
		c.begin(); c.oval_path(x + cos(a) * r * 0.58, y + sin(a) * r * 0.58, r * 0.36, r * 0.15, a); c.fill(cols[1])
	for j in 8:
		var a := TAU * (j + 0.5) / 8.0
		c.begin(); c.oval_path(x + cos(a) * r * 0.42, y + sin(a) * r * 0.42, r * 0.22, r * 0.1, a); c.fill(cols[2])
	_dot(c, x, y, r * 0.2, cols[3])
	for j in 16:
		var a := TAU * j / 16.0
		_dot(c, x + cos(a) * r * 1.08, y + sin(a) * r * 1.08, r * 0.05, cols[2])

# =====================================================================
# the arenas
# =====================================================================
static func _garage(c: Cv, hh: float, rng: RandomNumberGenerator) -> void:
	_rect(c, 0, 0, 360, hh, Color("#3a261b"))
	_lanes(c, hh, Color("#573a28"), Color("#5e3f2c"))
	_speckle(c, rng, 40, hh, Color(1, 0.9, 0.78, 0.06), Color(0, 0, 0, 0.1))
	# tyre tracks
	for x in [64.0, 282.0]:
		for off in [0.0, 18.0]:
			c.begin(); c.move(x + off, hh + 4); c.quad(x + off + 40, hh * 0.55, x + off - 16, -4)
			c.stroke(Color(0, 0, 0, 0.12), 6.5)
	# oil stains with a faint sheen
	for j in int(3 + hh / 110.0):
		var sx := rng.randf_range(24, 336)
		var sy := rng.randf_range(hh * 0.12, hh * 0.88)
		var sr := rng.randf_range(8, 15)
		_blob(c, rng, sx, sy, sr * 1.35, sr * 0.85, Color(0.06, 0.035, 0.03, 0.42))
		_blob(c, rng, sx - sr * 0.25, sy - sr * 0.15, sr * 0.6, sr * 0.36, Color(0.5, 0.35, 0.65, 0.13))
	# painted parking-bay lines between the lanes
	for x in [120.0, 240.0]:
		_dashed(c, x, 12, x, hh - 12, Color(0.95, 0.76, 0.23, 0.55), 2.4, 16, 9)
	_stripes(c, 3, 3, 354, 6, Color(0.95, 0.76, 0.23, 0.5), Color(0.05, 0.03, 0.02, 0.35), 10)
	_stripes(c, 3, hh - 9, 354, 6, Color(0.95, 0.76, 0.23, 0.5), Color(0.05, 0.03, 0.02, 0.35), 10)
	# floor drain
	_rrect(c, 166, hh / 2 - 22, 28, 15, 3, Color(0.07, 0.04, 0.03, 0.5))
	for j in 5: _seg(c, 171 + j * 4.5, hh / 2 - 19, 171 + j * 4.5, hh / 2 - 10, Color(0.6, 0.5, 0.42, 0.3), 1.4)
	# loose bolts and a wrench
	for j in int(4 + hh / 120.0): _hex(c, rng.randf_range(12, 348), rng.randf_range(24, hh - 24), 2.4, Color(0.75, 0.7, 0.64, 0.4))
	c.save(); c.translate(34, hh - 40); c.rotate(-0.8)
	_rrect(c, -2.4, -12, 4.8, 26, 2.2, Color(0.75, 0.7, 0.64, 0.33))
	c.begin(); c.arc(0, -15, 4.4, -PI * 0.2, PI * 1.2); c.stroke(Color(0.75, 0.7, 0.64, 0.33), 3.2)
	c.restore()

static func _school(c: Cv, hh: float, rng: RandomNumberGenerator) -> void:
	_rect(c, 0, 0, 360, hh, Color("#2b2230"))
	_lanes(c, hh, Color("#3e323f"), Color("#443745"))
	_speckle(c, rng, 45, hh, Color(1, 1, 1, 0.05), Color(0, 0, 0, 0.12), 0.4, 1.1)
	var chalk := Color(1, 0.97, 0.92, 0.42)
	var pink := Color(1, 0.62, 0.8, 0.42)
	var yel := Color(1, 0.88, 0.42, 0.45)
	var cyan := Color(0.55, 0.9, 1, 0.42)
	# wobbly chalk lane lines
	for x in [120.0, 240.0]:
		c.begin(); c.move(x, 10)
		var y := 10.0
		while y < hh - 10:
			y = minf(hh - 10, y + 16)
			c.line_to(x + rng.randf_range(-1.8, 1.8), y)
		c.stroke(Color(chalk, 0.26), 1.6)
	# painted court circle
	_ring(c, 180, hh / 2, minf(30, hh * 0.12), Color(1, 1, 1, 0.2), 2.4)
	# hopscotch in the left lane
	var s := minf(15.0, hh * 0.04)
	var by := hh * 0.88
	var rows := [1, 1, 2, 1, 2, 1]
	var num := 1
	for r in rows.size():
		var top: float = by - (r + 1) * s
		if rows[r] == 1:
			c.begin(); c.rect(60 - s / 2, top, s, s); c.stroke(chalk, 1.5)
			c.text(str(num), 60, top + s * 0.75, s * 0.6, Color(chalk, 0.5)); num += 1
		else:
			for q in 2:
				c.begin(); c.rect(60 - s + q * s, top, s, s); c.stroke(chalk, 1.5)
				c.text(str(num), 60 - s / 2 + q * s, top + s * 0.75, s * 0.6, Color(chalk, 0.5)); num += 1
	c.begin(); c.arc(60, by - rows.size() * s, s * 0.6, PI, TAU); c.stroke(chalk, 1.5)
	# chalk sun in the right lane
	var sx := 298.0
	var sy := hh * 0.3
	_ring(c, sx, sy, 10, yel, 1.8)
	for j in 10:
		var a := TAU * j / 10.0
		_seg(c, sx + cos(a) * 14, sy + sin(a) * 14, sx + cos(a) * 20, sy + sin(a) * 20, yel, 1.6)
	# tic-tac-toe in the left lane, top half
	var tx := 52.0
	var ty := hh * 0.26
	for q in 2:
		_seg(c, tx - 12 + 8 + q * 8, ty - 12, tx - 12 + 8 + q * 8, ty + 12, cyan, 1.4)
		_seg(c, tx - 12, ty - 12 + 8 + q * 8, tx + 12, ty - 12 + 8 + q * 8, cyan, 1.4)
	_ring(c, tx - 8, ty - 8, 2.6, pink, 1.2)
	_seg(c, tx + 5.5, ty + 5.5, tx + 10.5, ty + 10.5, yel, 1.2)
	_seg(c, tx + 10.5, ty + 5.5, tx + 5.5, ty + 10.5, yel, 1.2)
	# stars, a heart and a smiley
	_star(c, 168, hh * 0.2, 9, 4, 5, 0.1, pink, 1.5)
	_star(c, 206, hh * 0.78, 7, 3, 5, -0.2, yel, 1.4)
	c.begin(); c.move(300, hh * 0.72 + 7); c.bez(288, hh * 0.72 - 2, 293, hh * 0.72 - 11, 300, hh * 0.72 - 4)
	c.bez(307, hh * 0.72 - 11, 312, hh * 0.72 - 2, 300, hh * 0.72 + 7); c.stroke(pink, 1.6)
	_ring(c, 190, hh * 0.36, 9, chalk, 1.4)
	_dot(c, 187, hh * 0.36 - 2.5, 1.1, chalk)
	_dot(c, 193, hh * 0.36 - 2.5, 1.1, chalk)
	c.begin(); c.arc(190, hh * 0.36 + 0.5, 5, 0.3, PI - 0.3); c.stroke(chalk, 1.2)
	# a chalk arrow
	_seg(c, 270, hh * 0.86, 318, hh * 0.86, cyan, 1.5)
	_seg(c, 318, hh * 0.86, 311, hh * 0.86 - 5, cyan, 1.5)
	_seg(c, 318, hh * 0.86, 311, hh * 0.86 + 5, cyan, 1.5)

## Lantern light pools of the night market (shared by floor and ambient).
static func _market_lamps(hh: float) -> Array:
	var out := []
	var n := maxi(2, int(hh / 140.0))
	for j in n:
		var y := (j + 0.5) * hh / n
		out.append(Vector2(120, y + (14 if j % 2 == 0 else -14)))
		out.append(Vector2(240, y + (-14 if j % 2 == 0 else 14)))
	return out

static func _market(c: Cv, hh: float, rng: RandomNumberGenerator) -> void:
	_rect(c, 0, 0, 360, hh, Color("#141f29"))
	_lanes(c, hh, Color("#203243"), Color("#243849"))
	# cobblestones, a shade lighter than the lane, kept inside each lane
	var sw := 20.0
	var sh := 13.0
	for li in 3:
		var x0 := li * 120.0 + 2.0
		var x1 := x0 + 116.0
		var row := 0
		var y := 4.0
		while y < hh - 4.0:
			var x := x0 - (sw * 0.5 if row % 2 == 1 else 0.0)
			while x < x1:
				var a := maxf(x, x0)
				var b := minf(x + sw, x1)
				if b - a > 4.0:
					_rrect(c, a + 1, y + 1, b - a - 2, minf(sh, hh - 4.0 - y) - 2, 3.5, Color(0.6, 0.75, 0.88, rng.randf_range(0.05, 0.1)))
				x += sw
			y += sh
			row += 1
	# puddles
	for j in 3:
		var px := rng.randf_range(30, 330)
		var py := rng.randf_range(hh * 0.15, hh * 0.85)
		_blob(c, rng, px, py, rng.randf_range(14, 22), rng.randf_range(6, 9), Color(0.55, 0.75, 0.95, 0.12))
		_seg(c, px - 6, py - 1, px + 5, py - 1, Color(1, 0.8, 0.5, 0.18), 1.2)
	# lantern light pools
	for p in _market_lamps(hh):
		c.glow(p.x, p.y, 48, Color(1, 0.7, 0.35), 0.16)
	# dropped wrappers and petals
	for j in int(10 + hh / 40.0):
		c.save(); c.translate(rng.randf_range(8, 352), rng.randf_range(8, hh - 8)); c.rotate(rng.randf() * TAU)
		var col: Color = [Color(0.88, 0.3, 0.25, 0.4), Color(1, 0.8, 0.3, 0.38), Color(0.4, 0.85, 0.6, 0.3)][j % 3]
		_rect(c, -2.5, -1.5, 5, 3, col)
		c.restore()
	# stall awnings along both edges, top and bottom thirds
	for side in [0.0, 1.0]:
		var ex := 0.0 if side == 0.0 else 352.0
		for seg in [[6.0, hh * 0.3], [hh * 0.7, hh - 6.0]]:
			var y := float(seg[0])
			var k := 0
			while y < float(seg[1]):
				var y2 := minf(float(seg[1]), y + 12.0)
				_rect(c, ex, y, 8, y2 - y, Color(0.8, 0.27, 0.22, 0.7) if k % 2 == 0 else Color(0.95, 0.88, 0.75, 0.6))
				y = y2
				k += 1
			_seg(c, ex + (8.0 if side == 0.0 else 0.0), float(seg[0]), ex + (8.0 if side == 0.0 else 0.0), float(seg[1]), Color(0, 0, 0, 0.35), 1.0)

static func _market_amb(c: Cv, hh: float, t: float) -> void:
	var lamps := _market_lamps(hh)
	for j in lamps.size():
		var p: Vector2 = lamps[j]
		var f := 0.07 + 0.04 * sin(t * 2.3 + j * 1.7) + 0.02 * sin(t * 7.1 + j)
		c.glow(p.x, p.y, 40, Color(1, 0.72, 0.38), f)

static func _junkyard(c: Cv, hh: float, rng: RandomNumberGenerator) -> void:
	_rect(c, 0, 0, 360, hh, Color("#232517"))
	_lanes(c, hh, Color("#3b3e28"), Color("#41442c"))
	for j in int(hh / 14.0):
		var dark := rng.randf() < 0.6
		_blob(c, rng, rng.randf_range(4, 356), rng.randf_range(4, hh - 4), rng.randf_range(8, 20), rng.randf_range(5, 12),
			Color(0, 0, 0, 0.08) if dark else Color(1, 0.95, 0.7, 0.04))
	# caterpillar tracks
	for tr in [[30.0, hh * 0.9, 330.0, hh * 0.62], [20.0, hh * 0.22, 340.0, hh * 0.4]]:
		var a := Vector2(tr[0], tr[1])
		var b := Vector2(tr[2], tr[3])
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x)
		for side in [-1.0, 1.0]:
			var s := 0.0
			while s < a.distance_to(b):
				var p: Vector2 = a + d * s + n * side * 9.0
				c.save(); c.translate(p.x, p.y); c.rotate(d.angle())
				_rect(c, -1.6, -4, 3.2, 8, Color(0, 0, 0, 0.14))
				c.restore()
				s += 7.0
	# rusty plates with rivets
	for j in int(2 + hh / 160.0):
		c.save(); c.translate(rng.randf_range(24, 336), rng.randf_range(30, hh - 30)); c.rotate(rng.randf_range(-0.6, 0.6))
		_rect(c, -12, -8, 24, 16, Color(0.58, 0.32, 0.16, 0.4))
		_rect(c, -12, -8, 24, 4, Color(0.75, 0.45, 0.22, 0.25))
		for q in 4: _dot(c, -9 + (q % 2) * 18, -5 + (q / 2) * 10, 1.1, Color(0, 0, 0, 0.35))
		c.restore()
	# gears, bolts and a tyre
	for j in int(2 + hh / 140.0):
		_gear(c, rng.randf_range(16, 344), rng.randf_range(20, hh - 20), rng.randf_range(8, 14), 8 + j % 3, rng.randf() * TAU, Color(0.66, 0.64, 0.55, 0.3))
	for j in int(4 + hh / 100.0): _hex(c, rng.randf_range(10, 350), rng.randf_range(16, hh - 16), 2.2, Color(0.7, 0.68, 0.6, 0.35))
	var ty := hh * 0.66
	_ring(c, 318, ty, 13, Color(0.06, 0.06, 0.05, 0.5), 7)
	_ring(c, 318, ty, 13, Color(1, 1, 1, 0.05), 1)
	# rust-coloured lane marks
	for x in [120.0, 240.0]:
		_dashed(c, x, 10, x, hh - 10, Color(0.8, 0.45, 0.2, 0.4), 2, 10, 10)
	_blob(c, rng, 180, hh * 0.58, 18, 8, Color(0.04, 0.04, 0.03, 0.4))

static func _lab_goo(hh: float) -> Array:
	return [Vector2(54, hh * 0.38), Vector2(300, hh * 0.58), Vector2(176, hh * 0.84), Vector2(206, hh * 0.15)]

static func _lab(c: Cv, hh: float, rng: RandomNumberGenerator) -> void:
	_rect(c, 0, 0, 360, hh, Color("#12261e"))
	_lanes(c, hh, Color("#214539"), Color("#244c3f"))
	# tile grid
	for li in 3:
		var x0 := li * 120.0 + 2.0
		for q in range(1, 4):
			_seg(c, x0 + q * 29.0, 3, x0 + q * 29.0, hh - 3, Color(0, 0, 0, 0.2), 0.9)
		var y := 32.0
		while y < hh - 4:
			_seg(c, x0, y, x0 + 116, y, Color(0, 0, 0, 0.2), 0.9)
			_seg(c, x0, y + 1.2, x0 + 116, y + 1.2, Color(1, 1, 1, 0.035), 0.8)
			y += 29.0
	# hazard tape between the lanes
	for x in [118.0, 238.0]:
		_stripes(c, x, 3, 4, hh - 6, Color(1, 0.82, 0.2, 0.55), Color(0.05, 0.05, 0.04, 0.5), 7)
	# vents
	for p in [Vector2(30, hh * 0.12), Vector2(330, hh * 0.88)]:
		_rrect(c, p.x - 14, p.y - 9, 28, 18, 3, Color(0, 0, 0, 0.3))
		for q in 4: _seg(c, p.x - 10, p.y - 5 + q * 3.4, p.x + 10, p.y - 5 + q * 3.4, Color(0.7, 0.9, 0.85, 0.2), 1.2)
	# cables
	c.begin(); c.move(30, hh * 0.12 + 9); c.bez(40, hh * 0.3, 10, hh * 0.35, 22, hh * 0.5); c.stroke(Color(0, 0, 0, 0.28), 2.6)
	c.begin(); c.move(330, hh * 0.88 - 9); c.bez(320, hh * 0.7, 350, hh * 0.66, 338, hh * 0.5); c.stroke(Color(0, 0, 0, 0.28), 2.6)
	# warning sign decal
	var wx := 300.0
	var wy := hh * 0.24
	c.begin(); c.move(wx, wy - 12); c.line_to(wx + 13, wy + 10); c.line_to(wx - 13, wy + 10); c.close(); c.fill(Color(1, 0.82, 0.2, 0.32))
	_seg(c, wx, wy - 4, wx, wy + 3, Color(0, 0, 0, 0.4), 2.4)
	_dot(c, wx, wy + 6.5, 1.3, Color(0, 0, 0, 0.4))
	# scanner rings at the centre
	_ring(c, 180, hh / 2, minf(34, hh * 0.13), Color(0.45, 1, 0.85, 0.2), 1.6)
	_ring(c, 180, hh / 2, minf(24, hh * 0.09), Color(0.45, 1, 0.85, 0.14), 1.0)
	for a in [0.0, PI / 2, PI, PI * 1.5]:
		_seg(c, 180 + cos(a) * 28, hh / 2 + sin(a) * 28, 180 + cos(a) * 40, hh / 2 + sin(a) * 40, Color(0.45, 1, 0.85, 0.22), 1.4)
	# glowing goo puddles
	for p in _lab_goo(hh):
		_blob(c, rng, p.x, p.y, rng.randf_range(11, 16), rng.randf_range(6, 9), Color(0.45, 1, 0.35, 0.3))
		_blob(c, rng, p.x - 2, p.y - 1, 5, 2.5, Color(0.8, 1, 0.7, 0.3))
		_dot(c, p.x + 14, p.y + 4, 2, Color(0.45, 1, 0.35, 0.3))

static func _lab_amb(c: Cv, hh: float, t: float) -> void:
	var goo := _lab_goo(hh)
	for j in goo.size():
		var p: Vector2 = goo[j]
		c.glow(p.x, p.y, 26, Color(0.5, 1, 0.4), 0.14 + 0.07 * sin(t * 1.8 + j * 2.1))
	# slow scan line
	var y := fmod(t * 40.0, hh + 80.0) - 40.0
	_rect(c, 0, y, 360, 2.0, Color(0.45, 1, 0.85, 0.08))
	_rect(c, 0, y - 10, 360, 10, Color(0.45, 1, 0.85, 0.03))

static func _rooftop(c: Cv, hh: float, rng: RandomNumberGenerator) -> void:
	_rect(c, 0, 0, 360, hh, Color("#150d20"))
	_lanes(c, hh, Color("#281a39"), Color("#2c1d40"))
	_speckle(c, rng, 50, hh, Color(1, 0.9, 1, 0.06), Color(0, 0, 0, 0.16), 0.4, 1.0)
	# tar seams
	var y := 70.0
	while y < hh - 10:
		_seg(c, 2, y, 358, y + rng.randf_range(-3, 3), Color(0, 0, 0, 0.25), 1.6)
		y += 78.0
	# helipad
	var r := minf(34.0, hh * 0.13)
	_ring(c, 180, hh / 2, r, Color(1, 1, 1, 0.16), 3)
	_seg(c, 180 - r * 0.32, hh / 2 - r * 0.42, 180 - r * 0.32, hh / 2 + r * 0.42, Color(1, 1, 1, 0.16), 3.6)
	_seg(c, 180 + r * 0.32, hh / 2 - r * 0.42, 180 + r * 0.32, hh / 2 + r * 0.42, Color(1, 1, 1, 0.16), 3.6)
	_seg(c, 180 - r * 0.32, hh / 2, 180 + r * 0.32, hh / 2, Color(1, 1, 1, 0.16), 3.6)
	# roof fans in two corners
	for p in [Vector2(36, hh * 0.1), Vector2(324, hh * 0.9)]:
		_rrect(c, p.x - 16, p.y - 13, 32, 26, 4, Color(0.55, 0.55, 0.7, 0.2))
		_ring(c, p.x, p.y, 9, Color(0, 0, 0, 0.3), 1.4)
		for q in 3:
			var a := q * TAU / 3.0
			_seg(c, p.x, p.y, p.x + cos(a) * 8, p.y + sin(a) * 8, Color(0, 0, 0, 0.3), 2.2)
	# puddles catching the neon
	for j in 3:
		var px := rng.randf_range(30, 330)
		_blob(c, rng, px, rng.randf_range(hh * 0.2, hh * 0.8), rng.randf_range(12, 20), rng.randf_range(5, 8),
			Color(1, 0.35, 0.85, 0.1) if px < 180 else Color(0.3, 0.95, 1, 0.1))
	# neon strips between the lanes
	for x in [120.0, 240.0]:
		var col := Color(1, 0.35, 0.85) if x == 120.0 else Color(0.3, 0.95, 1)
		_seg(c, x, 8, x, hh - 8, Color(col, 0.08), 10)
		_seg(c, x, 8, x, hh - 8, Color(col, 0.16), 4.5)
		_seg(c, x, 8, x, hh - 8, Color(col.lightened(0.45), 0.7), 1.3)

static func _rooftop_amb(c: Cv, hh: float, t: float) -> void:
	for j in 2:
		var x := 120.0 + j * 120.0
		var col := Color(1, 0.35, 0.85) if j == 0 else Color(0.3, 0.95, 1)
		# a steady hum with a short flicker every few seconds
		var ph := fmod(t + j * 2.7, 5.3)
		var on := 0.0 if (ph > 4.9 and ph < 5.0) or (ph > 5.1 and ph < 5.17) else 1.0
		var a := (0.08 + 0.03 * sin(t * 3.0 + j)) * on
		_seg(c, x, 8, x, hh - 8, Color(col, a), 7)
		for q in 3:
			c.glow(x, hh * (0.2 + q * 0.3), 30, col, a * 1.2)

static func _bar(c: Cv, hh: float, rng: RandomNumberGenerator) -> void:
	_rect(c, 0, 0, 360, hh, Color("#22120a"))
	_lanes(c, hh, Color("#4a2a14"), Color("#512e16"))
	# planks
	for li in 3:
		var x0 := li * 120.0 + 2.0
		for p in 4:
			var px := x0 + p * 29.0
			var y := 3.0 - rng.randf_range(0, 80)
			while y < hh - 3:
				var y2 := minf(hh - 3, y + rng.randf_range(70, 150))
				var y1 := maxf(3.0, y)
				_rect(c, px + 0.6, y1, 27.8, y2 - y1, Color(1, 0.85, 0.6, rng.randf_range(0.0, 0.05)) if rng.randf() < 0.5 else Color(0, 0, 0, rng.randf_range(0.0, 0.07)))
				# grain
				for g in 2:
					var gx := px + rng.randf_range(5, 24)
					c.begin(); c.move(gx, y1 + 4); c.quad(gx + rng.randf_range(-3, 3), (y1 + y2) / 2, gx, y2 - 4)
					c.stroke(Color(0, 0, 0, 0.07), 0.8)
				if y2 < hh - 3:
					_seg(c, px + 0.6, y2, px + 28.4, y2, Color(0, 0, 0, 0.35), 1.1)
					_dot(c, px + 4, y2 - 3, 0.9, Color(1, 0.85, 0.6, 0.25))
					_dot(c, px + 25, y2 - 3, 0.9, Color(1, 0.85, 0.6, 0.25))
				y = y2
			if p > 0: _seg(c, px, 3, px, hh - 3, Color(0, 0, 0, 0.32), 1.1)
	# round rug in the middle
	var rr := minf(40.0, hh * 0.15)
	_dot(c, 180, hh / 2, rr, Color(0.45, 0.08, 0.06, 0.45))
	_ring(c, 180, hh / 2, rr * 0.78, Color(0.9, 0.65, 0.25, 0.35), 2)
	_ring(c, 180, hh / 2, rr * 0.5, Color(0.9, 0.65, 0.25, 0.25), 1.4)
	# flames painted at both ends
	for end in [0, 1]:
		for q in 7:
			var fx := 26.0 + q * 51.0
			var base := 3.0 if end == 0 else hh - 3.0
			var dir := 1.0 if end == 0 else -1.0
			var fh := rng.randf_range(16, 26)
			c.begin(); c.move(fx - 11, base)
			c.quad(fx - 12, base + dir * fh * 0.6, fx - 2, base + dir * fh)
			c.quad(fx - 4, base + dir * fh * 0.5, fx + 3, base + dir * fh * 0.7)
			c.quad(fx + 10, base + dir * fh * 0.4, fx + 11, base)
			c.close(); c.fill(Color(0.95, 0.45, 0.12, 0.42))
			c.begin(); c.move(fx - 5, base); c.quad(fx - 5, base + dir * fh * 0.4, fx, base + dir * fh * 0.55); c.quad(fx + 5, base + dir * fh * 0.3, fx + 5, base); c.close()
			c.fill(Color(1, 0.82, 0.3, 0.45))
	# bottle caps
	for j in int(6 + hh / 60.0):
		var bx := rng.randf_range(10, 350)
		var by := rng.randf_range(30, hh - 30)
		var col: Color = [Color(0.85, 0.2, 0.2, 0.6), Color(0.95, 0.75, 0.25, 0.6), Color(0.8, 0.82, 0.85, 0.55)][j % 3]
		_dot(c, bx, by, 3.2, col)
		_ring(c, bx, by, 3.2, Color(0, 0, 0, 0.3), 0.8)
		_dot(c, bx - 0.8, by - 0.8, 1.1, Color(1, 1, 1, 0.25))

static func _carpet_posts(hh: float) -> Array:
	var out := []
	var n := maxi(2, int(hh / 80.0))
	for x in [120.0, 240.0]:
		for j in n + 1:
			out.append(Vector2(x, 14.0 + (hh - 28.0) * j / n))
	return out

static func _carpet(c: Cv, hh: float, rng: RandomNumberGenerator) -> void:
	_rect(c, 0, 0, 360, hh, Color("#1b0a0f"))
	# polished floor shine
	for j in 6:
		var x := rng.randf_range(-100, 360)
		c.begin(); c.move(x, hh); c.line_to(x + 30, hh); c.line_to(x + 130, 0); c.line_to(x + 100, 0); c.close(); c.fill(Color(1, 1, 1, 0.02))
	# the carpets
	for li in 3:
		var x0 := li * 120.0 + 5.0
		_rect(c, x0, 0, 110, hh, Color("#7c1727") if li != 1 else Color("#84192b"))
		var x := x0 + 6.0
		while x < x0 + 106:
			_seg(c, x, 0, x, hh, Color(0, 0, 0, 0.06), 0.8)
			x += 6.0
		_seg(c, x0 + 4, 0, x0 + 4, hh, Color(GOLD, 0.7), 1.6)
		_seg(c, x0 + 106, 0, x0 + 106, hh, Color(GOLD, 0.7), 1.6)
		_seg(c, x0 + 7, 0, x0 + 7, hh, Color(GOLD, 0.3), 0.8)
		_seg(c, x0 + 103, 0, x0 + 103, hh, Color(GOLD, 0.3), 0.8)
		# walk-of-fame stars
		for q in 2:
			var sy := hh * (0.3 + q * 0.4) + (li - 1) * 22.0
			_star(c, x0 + 55, sy, 11, 4.6, 5, 0, Color(GOLD, 0.16))
			_star(c, x0 + 55, sy, 11, 4.6, 5, 0, Color(GOLD, 0.4), 1.3)
	# velvet ropes and gold posts between the lanes
	var posts := _carpet_posts(hh)
	for j in posts.size() - 1:
		var a: Vector2 = posts[j]
		var b: Vector2 = posts[j + 1]
		if a.x != b.x: continue
		c.begin(); c.move(a.x, a.y); c.quad(a.x + 6, (a.y + b.y) / 2, b.x, b.y); c.stroke(Color(0.25, 0, 0.05, 0.5), 4)
		c.begin(); c.move(a.x, a.y); c.quad(a.x + 6, (a.y + b.y) / 2, b.x, b.y); c.stroke(Color("#c4172f"), 2.4)
	for p in posts:
		_dot(c, p.x + 1, p.y + 2, 4.6, Color(0, 0, 0, 0.3))
		_dot(c, p.x, p.y, 4.4, Color("#1d1a2b"))
		_dot(c, p.x, p.y, 3.3, GOLD)
		_dot(c, p.x - 1, p.y - 1, 1.2, Color(1, 1, 0.85, 0.8))

static func _carpet_amb(c: Cv, hh: float, t: float) -> void:
	# camera flashes from both sides
	for j in 6:
		var x := 6.0 if j % 2 == 0 else 354.0
		var y := hh * (0.15 + 0.14 * j)
		var ph := fmod(t * (0.35 + j * 0.07) + j * 0.37, 1.0)
		var k := maxf(0.0, 1.0 - ph * 9.0)
		if k <= 0.0: continue
		c.glow(x, y, 46, Color(1, 1, 1), 0.55 * k)
		_star(c, x + (8 if j % 2 == 0 else -8), y, 7 * k + 2, 1.5, 4, 0.4, Color(1, 1, 1, 0.8 * k))

static func _substation(c: Cv, hh: float, rng: RandomNumberGenerator) -> void:
	_rect(c, 0, 0, 360, hh, Color("#25220f"))
	_speckle(c, rng, 70, hh, Color(1, 0.95, 0.75, 0.1), Color(0, 0, 0, 0.18), 0.6, 1.5)
	_lanes(c, hh, Color("#454020"), Color("#4b4523"), 7.0)
	# pad joints
	for li in 3:
		var x0 := li * 120.0 + 7.0
		var y := 70.0
		while y < hh - 10:
			_seg(c, x0, y, x0 + 106, y, Color(0, 0, 0, 0.24), 1.2)
			_seg(c, x0, y + 1.3, x0 + 106, y + 1.3, Color(1, 1, 1, 0.04), 0.8)
			y += 70.0
	_stripes(c, 7, 6, 346, 6, Color(1, 0.82, 0.2, 0.5), Color(0.05, 0.05, 0.04, 0.45), 10)
	_stripes(c, 7, hh - 12, 346, 6, Color(1, 0.82, 0.2, 0.5), Color(0.05, 0.05, 0.04, 0.45), 10)
	# cables in the gravel between the pads, with clamps
	for x in [120.0, 240.0]:
		for off in [-2.4, 2.4]:
			c.begin(); c.move(x + off, 0)
			var y := 0.0
			while y < hh:
				y += 30
				c.line_to(x + off + sin(y * 0.05 + off) * 0.9, y)
			c.stroke(Color(0.05, 0.05, 0.04, 0.75), 2.6)
		var y2 := 25.0
		while y2 < hh:
			_rect(c, x - 5, y2 - 1.5, 10, 3, Color(0.7, 0.7, 0.62, 0.55))
			y2 += 45.0
	# high-voltage signs
	for p in [Vector2(60, hh * 0.3), Vector2(300, hh * 0.7), Vector2(180, hh * 0.12)]:
		c.begin(); c.move(p.x, p.y - 13); c.line_to(p.x + 14, p.y + 11); c.line_to(p.x - 14, p.y + 11); c.close()
		c.fill(Color(1, 0.82, 0.2, 0.36))
		c.begin(); c.move(p.x, p.y - 13); c.line_to(p.x + 14, p.y + 11); c.line_to(p.x - 14, p.y + 11); c.close()
		c.stroke(Color(0, 0, 0, 0.35), 1.4)
		c.begin(); c.move(p.x + 2, p.y - 6); c.line_to(p.x - 4, p.y + 3); c.line_to(p.x + 1, p.y + 3); c.line_to(p.x - 2, p.y + 9)
		c.stroke(Color(0, 0, 0, 0.45), 1.8)

static func _substation_amb(c: Cv, hh: float, t: float) -> void:
	for j in 3:
		var period := 2.3 + j * 0.9
		var ph := fmod(t + j * 1.3, period)
		if ph > 0.16: continue
		var x := 120.0 if j % 2 == 0 else 240.0
		var cyc := int((t + j * 1.3) / period)
		var y := fmod(cyc * 173.0 + j * 97.0, maxf(40.0, hh - 40.0)) + 20.0
		c.glow(x, y, 26, Color(0.6, 0.9, 1), 0.55)
		c.begin(); c.move(x - 10, y - 8)
		for q in 5: c.line_to(x - 10 + (q + 1) * 4.0, y - 8 + (q + 1) * 3.2 + (4.0 if q % 2 == 0 else -4.0))
		c.stroke(Color(0.85, 0.97, 1, 0.85), 1.4)

static func _gym(c: Cv, hh: float, rng: RandomNumberGenerator) -> void:
	_rect(c, 0, 0, 360, hh, Color("#3e2612"))
	_lanes(c, hh, Color("#7a5131"), Color("#7f5534"))
	# boards
	for li in 3:
		var x0 := li * 120.0 + 2.0
		for p in 10:
			var px := x0 + p * 11.6
			if p > 0: _seg(c, px, 3, px, hh - 3, Color(0, 0, 0, 0.13), 0.8)
			var y := rng.randf_range(10, 120)
			while y < hh - 10:
				_seg(c, px + 0.5, y, px + 11.1, y, Color(0, 0, 0, 0.12), 0.8)
				y += rng.randf_range(80, 160)
			_rect(c, px + 0.5, 3, 10.6, hh - 6, Color(1, 0.9, 0.7, rng.randf_range(0.0, 0.04)))
	var white := Color(1, 1, 1, 0.55)
	var blue := Color("#2a5a7a")
	# painted keys at both ends
	var kh := hh * 0.2
	_rect(c, 138, 3, 84, kh, Color(blue, 0.8))
	_rect(c, 138, hh - 3 - kh, 84, kh, Color(blue, 0.8))
	c.begin(); c.rect(138, 3, 84, kh); c.stroke(white, 2)
	c.begin(); c.rect(138, hh - 3 - kh, 84, kh); c.stroke(white, 2)
	var fr := minf(28.0, hh * 0.08)
	_ring(c, 180, 3 + kh, fr, white, 2)
	_ring(c, 180, hh - 3 - kh, fr, white, 2)
	# three-point arcs
	var R := minf(150.0, hh * 0.36)
	c.save(); c.begin(); c.rect(2, 3, 356, hh - 6); c.clip()
	c.begin(); c.arc(180, 3, R, 0.0, PI); c.stroke(white, 2.2)
	c.begin(); c.arc(180, hh - 3, R, PI, TAU); c.stroke(white, 2.2)
	c.restore()
	# centre circle with the club star
	var cr := minf(30.0, hh * 0.11)
	_dot(c, 180, hh / 2, cr, Color(blue, 0.55))
	_ring(c, 180, hh / 2, cr, white, 2.2)
	_star(c, 180, hh / 2, cr * 0.55, cr * 0.23, 5, 0, Color(1, 0.8, 0.3, 0.6))
	_seg(c, 2, hh / 2, 358, hh / 2, white, 2.2)
	# boundary
	c.begin(); c.rect(7, 8, 346, hh - 16); c.stroke(Color(1, 1, 1, 0.35), 1.8)

static func _server_leds(hh: float) -> Array:
	var out := []
	for x in [120.0, 240.0]:
		var y := 16.0
		while y < hh - 10:
			out.append(Vector2(x, y))
			y += 22.0
	return out

static func _servers(c: Cv, hh: float, rng: RandomNumberGenerator) -> void:
	_rect(c, 0, 0, 360, hh, Color("#0d1322"))
	_lanes(c, hh, Color("#1b2740"), Color("#1e2b46"), 6.0)
	# raised floor tiles
	for li in 3:
		var x0 := li * 120.0 + 6.0
		var tw := 108.0 / 3.0
		var y := 3.0
		while y < hh - 3:
			var y2 := minf(hh - 3, y + tw)
			for q in 3:
				var tx := x0 + q * tw
				c.begin(); c.rect(tx + 0.8, y + 0.8, tw - 1.6, y2 - y - 1.6); c.stroke(Color(0, 0, 0, 0.35), 1.2)
				_seg(c, tx + 1.6, y + 1.6, tx + tw - 1.6, y + 1.6, Color(1, 1, 1, 0.05), 0.8)
				if rng.randf() < 0.25 and y2 - y > 20:
					for dy in 3:
						for dx in 3:
							_dot(c, tx + 9 + dx * (tw - 18) / 2.0, y + 9 + dy * (y2 - y - 18) / 2.0, 1.1, Color(0, 0, 0, 0.35))
			y = y2
	# cable trays in the gaps
	for x in [120.0, 240.0]:
		_rect(c, x - 6, 0, 12, hh, Color(0.02, 0.03, 0.06, 0.7))
		var cols := [Color(0.3, 0.6, 1, 0.55), Color(1, 0.8, 0.25, 0.45), Color(1, 0.35, 0.35, 0.4)]
		for q in 3:
			c.begin(); c.move(x - 3 + q * 3, 0)
			var y := 0.0
			while y < hh:
				y += 24
				c.line_to(x - 3 + q * 3 + sin(y * 0.07 + q) * 0.8, y)
			c.stroke(cols[q], 0.9)
	for p in _server_leds(hh):
		_dot(c, p.x, p.y, 1.4, Color(0.2, 0.3, 0.25, 0.8))
	# floor arrows of the cold aisle
	for li in 3:
		var ax := li * 120.0 + 60.0
		for q in 2:
			var ay := hh * (0.38 + q * 0.24)
			var d := -1.0 if q == 0 else 1.0
			c.begin(); c.move(ax - 10, ay); c.line_to(ax, ay + d * 7); c.line_to(ax + 10, ay); c.stroke(Color(0.4, 0.8, 1, 0.16), 2.4)

static func _servers_amb(c: Cv, hh: float, t: float) -> void:
	var leds := _server_leds(hh)
	for j in leds.size():
		var p: Vector2 = leds[j]
		var tick := int(t * (2.0 + (j % 5) * 0.7) + j * 3)
		var h := (tick * 7919 + j * 104729) % 11
		if h < 4: continue
		var col := Color(0.35, 1, 0.5) if h % 3 != 0 else Color(0.35, 0.75, 1)
		# glow sprites only: cheap enough to redraw every frame
		c.glow(p.x, p.y, 2.6, col.lightened(0.6), 1.0)
		c.glow(p.x, p.y, 7, col, 0.45)

static func _festival_lamps(hh: float) -> Array:
	var out := []
	for x in [120.0, 240.0]:
		var y := 12.0
		while y < hh - 8:
			out.append(Vector2(x, y))
			y += 26.0
	return out

static func _festival(c: Cv, hh: float, rng: RandomNumberGenerator) -> void:
	_rect(c, 0, 0, 360, hh, Color("#1e0916"))
	_lanes(c, hh, Color("#34122a"), Color("#3a1430"))
	_speckle(c, rng, 30, hh, Color(1, 0.8, 0.9, 0.05), Color(0, 0, 0, 0.12))
	var pal := [Color(1, 0.45, 0.6, 0.35), Color(1, 0.62, 0.2, 0.5), Color(1, 0.88, 0.35, 0.5), Color(0.35, 0.9, 0.8, 0.6)]
	var pal2 := [Color(0.35, 0.9, 0.8, 0.3), Color(0.55, 0.45, 1, 0.45), Color(1, 0.45, 0.6, 0.5), Color(1, 0.88, 0.35, 0.6)]
	var br := minf(32.0, hh * 0.12)
	_rosette(c, 180, hh / 2, br, pal)
	_rosette(c, 58, hh * 0.27, br * 0.62, pal2)
	_rosette(c, 302, hh * 0.73, br * 0.62, pal2)
	_rosette(c, 296, hh * 0.24, br * 0.45, pal)
	_rosette(c, 64, hh * 0.76, br * 0.45, pal)
	# confetti
	for j in int(hh / 9.0):
		c.save(); c.translate(rng.randf_range(4, 356), rng.randf_range(4, hh - 4)); c.rotate(rng.randf() * TAU)
		var col: Color = [Color(1, 0.4, 0.6), Color(1, 0.85, 0.3), Color(0.4, 0.9, 1), Color(0.6, 1, 0.45), Color(0.75, 0.55, 1)][j % 5]
		_rect(c, -2, -1, 4, 2, Color(col, 0.45))
		c.restore()
	# lamp line between the lanes
	for p in _festival_lamps(hh):
		c.glow(p.x, p.y, 14, Color(1, 0.75, 0.35), 0.3)
		_dot(c, p.x, p.y, 1.8, Color(1, 0.85, 0.5, 0.85))

static func _festival_amb(c: Cv, hh: float, t: float) -> void:
	var lamps := _festival_lamps(hh)
	for j in lamps.size():
		var p: Vector2 = lamps[j]
		var a := 0.12 + 0.12 * sin(t * 2.6 + j * 0.9)
		c.glow(p.x, p.y, 12, Color(1, 0.8, 0.4), a)
	# fireworks light up the ends now and then
	for j in 2:
		var period := 3.7 + j * 1.6
		var ph := fmod(t + j * 1.9, period)
		var k := maxf(0.0, 1.0 - ph / 0.9)
		if k <= 0.0: continue
		var cyc := int((t + j * 1.9) / period)
		var col: Color = [Color(1, 0.4, 0.6), Color(1, 0.85, 0.3), Color(0.4, 0.9, 1), Color(0.6, 1, 0.45)][(cyc + j) % 4]
		var x := 60.0 + fmod(cyc * 97.0 + j * 140.0, 240.0)
		c.glow(x, 0.0 if j == 0 else hh, 110, col, 0.28 * k)

static func _legends(c: Cv, hh: float, rng: RandomNumberGenerator) -> void:
	_rect(c, 0, 0, 360, hh, Color("#1c1309"))
	_lanes(c, hh, Color("#47311a"), Color("#4e371d"))
	# marble slabs and veins
	for li in 3:
		var x0 := li * 120.0 + 2.0
		var y := 60.0
		while y < hh - 6:
			_seg(c, x0, y, x0 + 116, y, Color(0, 0, 0, 0.22), 1.1)
			y += 60.0
		for v in int(2 + hh / 150.0):
			var vx := x0 + rng.randf_range(10, 106)
			var vy := rng.randf_range(10, hh - 60)
			c.begin(); c.move(vx, vy)
			c.bez(vx + rng.randf_range(-30, 30), vy + 20, vx + rng.randf_range(-30, 30), vy + 35, vx + rng.randf_range(-20, 20), vy + 55)
			c.stroke(Color(1, 0.95, 0.8, 0.08), 0.9)
		# gold inlay
		c.begin(); c.rect(x0 + 6, 9, 104, hh - 18); c.stroke(Color(GOLD, 0.45), 1.2)
		for cy in [9.0, hh - 9.0]:
			for cx in [x0 + 6, x0 + 110]:
				c.begin(); c.move(cx, cy - 4); c.line_to(cx + 4, cy); c.line_to(cx, cy + 4); c.line_to(cx - 4, cy); c.close(); c.fill(Color(GOLD, 0.7))
	# laurel emblem in the middle
	var r := minf(36.0, hh * 0.13)
	for side in [-1.0, 1.0]:
		for q in 7:
			var a: float = PI / 2 + side * (0.35 + q * 0.32)
			var px := 180 + cos(a) * r
			var py := hh / 2 + sin(a) * r * 0.95
			c.begin(); c.oval_path(px, py, r * 0.2, r * 0.08, a + side * 0.9); c.fill(Color(GOLD, 0.42))
	_star(c, 180, hh / 2 - r * 0.05, r * 0.42, r * 0.18, 5, 0, Color(GOLD, 0.5))
	_ring(c, 180, hh / 2, r * 1.32, Color(GOLD, 0.28), 1.4)
	# team pennants at the ends
	for end in [0, 1]:
		var y0 := 9.0 if end == 0 else hh - 9.0
		var d := 1.0 if end == 0 else -1.0
		var col := Color(RED, 0.4) if end == 0 else Color(BLUE, 0.4)
		for q in 3:
			var px := 60.0 + q * 120.0
			c.begin(); c.move(px - 12, y0); c.line_to(px + 12, y0); c.line_to(px + 12, y0 + d * 16); c.line_to(px, y0 + d * 24); c.line_to(px - 12, y0 + d * 16); c.close()
			c.fill(col)
			_star(c, px, y0 + d * 11, 4.5, 2, 5, 0, Color(GOLD, 0.6))

static func _legends_amb(c: Cv, hh: float, t: float) -> void:
	# a slow gold glint sweeping across
	var ph := fmod(t, 7.0) / 7.0
	var x := -160.0 + ph * 680.0
	c.begin(); c.move(x, hh); c.line_to(x + 34, hh); c.line_to(x + 34 + hh * 0.35, 0); c.line_to(x + hh * 0.35, 0); c.close()
	c.fill(Color(1, 0.9, 0.6, 0.05))
	var r := minf(36.0, hh * 0.13)
	for j in 3:
		var a := t * 0.6 + j * TAU / 3.0
		var k := 0.5 + 0.5 * sin(t * 2.2 + j * 2.0)
		_star(c, 180 + cos(a) * r * 1.32, hh / 2 + sin(a) * r * 1.32, 3.5 * k + 1, 1, 4, 0, Color(1, 0.95, 0.7, 0.6 * k))
