class_name Cv
extends RefCounted
## A small HTML5-canvas-like drawing API on top of a CanvasItem.
## Paths are tessellated into polygons in the item's local space; strokes are
## turned into polygons with Geometry2D.offset_polyline (round caps and joins),
## clipping uses Geometry2D.intersect_polygons, and every polygon gets a thin
## antialiased contour because 2D MSAA is not available on GLES3.

const TAU_ := PI * 2.0
static var _glow_tex: Texture2D
static var _font: Font

var ci: CanvasItem
var rid: RID
var xf := Transform2D.IDENTITY
var alpha := 1.0
var fill_c := Color.BLACK
var stroke_c := Color.BLACK
var lw := 1.0
var px := 1.0            # one screen pixel in local units (for AA contours)
var aa := true
var prof := false
var counts := {}
var clips: Array = []    # Array[PackedVector2Array]; only used when has_clip
var has_clip := false
var grad = null          # {a, b, c0, c1} linear gradient in local space, or null
var _stack: Array = []
var _subs: Array = []    # closed/open subpaths
var _closed: Array = []
var _cur := PackedVector2Array()

func _init(item: CanvasItem = null) -> void:
	if item:
		bind(item)

func bind(item: CanvasItem) -> void:
	ci = item
	rid = item.get_canvas_item()
	xf = Transform2D.IDENTITY
	alpha = 1.0
	has_clip = false
	clips = []
	grad = null
	_stack.clear()
	var s := item.get_global_transform_with_canvas().get_scale()
	px = 1.0 / maxf(0.001, absf(s.x))

static func glow_tex() -> Texture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_glow_tex = t
	return _glow_tex

static func font() -> Font:
	if _font == null:
		_font = load("res://fonts/LilitaOne-Regular.ttf")
	return _font

# ---------------- state ----------------
func save() -> void:
	_stack.append([xf, alpha, fill_c, stroke_c, lw, clips, has_clip, grad])

func restore() -> void:
	if _stack.is_empty():
		return
	var s: Array = _stack.pop_back()
	xf = s[0]; alpha = s[1]; fill_c = s[2]; stroke_c = s[3]; lw = s[4]
	clips = s[5]; has_clip = s[6]; grad = s[7]

func translate(x: float, y: float) -> void:
	xf = xf * Transform2D(0.0, Vector2(x, y))

func rotate(a: float) -> void:
	if a != 0.0:
		xf = xf * Transform2D(a, Vector2.ZERO)

func scale(sx: float, sy: float) -> void:
	xf = xf * Transform2D(Vector2(sx, 0), Vector2(0, sy), Vector2.ZERO)

func _xs() -> float:
	return sqrt(absf(xf.determinant()))

# ---------------- paths ----------------
func begin() -> void:
	_subs.clear()
	_closed.clear()
	_cur = PackedVector2Array()

func _flush(closed: bool) -> void:
	if _cur.size() >= 2:
		_subs.append(_cur)
		_closed.append(closed)
	_cur = PackedVector2Array()

func move(x: float, y: float) -> void:
	_flush(false)
	_cur.append(xf * Vector2(x, y))

func line_to(x: float, y: float) -> void:
	_cur.append(xf * Vector2(x, y))

func quad(cx: float, cy: float, x: float, y: float) -> void:
	var c := xf * Vector2(cx, cy)
	var e := xf * Vector2(x, y)
	if _cur.is_empty():
		_cur.append(c)
	var s := _cur[_cur.size() - 1]
	var n := clampi(int((s.distance_to(c) + c.distance_to(e)) / px * 0.12) + 3, 4, 14)
	for i in range(1, n + 1):
		var t := float(i) / n
		var u := 1.0 - t
		_cur.append(s * (u * u) + c * (2.0 * u * t) + e * (t * t))

func bez(c1x: float, c1y: float, c2x: float, c2y: float, x: float, y: float) -> void:
	var c1 := xf * Vector2(c1x, c1y)
	var c2 := xf * Vector2(c2x, c2y)
	var e := xf * Vector2(x, y)
	if _cur.is_empty():
		_cur.append(c1)
	var s := _cur[_cur.size() - 1]
	var n := clampi(int((s.distance_to(c1) + c1.distance_to(c2) + c2.distance_to(e)) / px * 0.12) + 4, 6, 18)
	for i in range(1, n + 1):
		var t := float(i) / n
		var u := 1.0 - t
		_cur.append(s * (u * u * u) + c1 * (3.0 * u * u * t) + c2 * (3.0 * u * t * t) + e * (t * t * t))

func ellipse(x: float, y: float, rx: float, ry: float, rot: float = 0.0, a0: float = 0.0, a1: float = TAU_, ccw: bool = false) -> void:
	var sweep := a1 - a0
	if not ccw:
		if sweep >= TAU_: sweep = TAU_
		else:
			sweep = fposmod(sweep, TAU_)
	else:
		if -sweep >= TAU_: sweep = -TAU_
		else:
			sweep = -fposmod(-sweep, TAU_)
	var rpx := maxf(absf(rx), absf(ry)) * _xs() / px
	var n := clampi(int(sqrt(rpx) * 4.0 * absf(sweep) / TAU_) + 3, 3, 64)
	var cr := cos(rot)
	var sr := sin(rot)
	for i in range(n + 1):
		var a := a0 + sweep * i / n
		var ex := cos(a) * rx
		var ey := sin(a) * ry
		_cur.append(xf * Vector2(x + ex * cr - ey * sr, y + ex * sr + ey * cr))

func arc(x: float, y: float, r: float, a0: float = 0.0, a1: float = TAU_, ccw: bool = false) -> void:
	ellipse(x, y, r, r, 0.0, a0, a1, ccw)

func circle(x: float, y: float, r: float) -> void:
	_flush(false)
	ellipse(x, y, r, r)
	_flush(true)

func oval_path(x: float, y: float, rx: float, ry: float, rot: float = 0.0) -> void:
	_flush(false)
	ellipse(x, y, rx, ry, rot)
	_flush(true)

func rect(x: float, y: float, w: float, h: float) -> void:
	_flush(false)
	_cur.append(xf * Vector2(x, y))
	_cur.append(xf * Vector2(x + w, y))
	_cur.append(xf * Vector2(x + w, y + h))
	_cur.append(xf * Vector2(x, y + h))
	_flush(true)

func round_rect(x: float, y: float, w: float, h: float, r: float) -> void:
	_flush(false)
	if w < 0: x += w; w = -w
	if h < 0: y += h; h = -h
	r = minf(r, minf(w, h) * 0.5)
	if r <= 0.0:
		rect(x, y, w, h)
		return
	ellipse(x + w - r, y + r, r, r, 0, -PI * 0.5, 0)
	ellipse(x + w - r, y + h - r, r, r, 0, 0, PI * 0.5)
	ellipse(x + r, y + h - r, r, r, 0, PI * 0.5, PI)
	ellipse(x + r, y + r, r, r, 0, PI, PI * 1.5)
	_flush(true)

func close() -> void:
	if _cur.size() >= 2:
		var first := _cur[0]
		_flush(true)
		_cur.append(first)
	else:
		_cur = PackedVector2Array()

func _all() -> Array:
	# returns [subs, closed] including the open current subpath
	var subs := _subs.duplicate()
	var cl := _closed.duplicate()
	if _cur.size() >= 2:
		subs.append(_cur)
		cl.append(false)
	return [subs, cl]

# ---------------- painting ----------------
func _col(c: Color) -> Color:
	return Color(c.r, c.g, c.b, c.a * alpha)

func _emit(poly: PackedVector2Array, c: Color, contour: bool) -> void:
	if prof: counts["emit"] = counts.get("emit", 0) + 1; counts["pts"] = counts.get("pts", 0) + poly.size()
	if poly.size() < 3:
		return
	var tri := Geometry2D.triangulate_polygon(poly)
	if tri.is_empty():
		var fixed := Geometry2D.merge_polygons(poly, PackedVector2Array())
		for p in fixed:
			if not Geometry2D.is_polygon_clockwise(p) or fixed.size() == 1:
				var t2 := Geometry2D.triangulate_polygon(p)
				if not t2.is_empty():
					_emit_tri(p, t2, c, contour)
		return
	_emit_tri(poly, tri, c, contour)

func _emit_tri(poly: PackedVector2Array, tri: PackedInt32Array, c: Color, contour: bool) -> void:
	if grad != null:
		var cols := PackedColorArray()
		cols.resize(poly.size())
		var a: Vector2 = grad.a
		var d: Vector2 = grad.b - grad.a
		var l2 := maxf(0.0001, d.length_squared())
		for i in poly.size():
			var t := clampf((poly[i] - a).dot(d) / l2, 0.0, 1.0)
			cols[i] = _col((grad.c0 as Color).lerp(grad.c1, t))
		RenderingServer.canvas_item_add_triangle_array(rid, tri, poly, cols)
		return
	var cols := PackedColorArray()
	cols.resize(poly.size())
	cols.fill(c)
	RenderingServer.canvas_item_add_triangle_array(rid, tri, poly, cols)
	if contour and aa:
		var q := poly.duplicate()
		q.append(poly[0])
		RenderingServer.canvas_item_add_polyline(rid, q, PackedColorArray([c]), px, true)

func _paint(poly: PackedVector2Array, c: Color, contour: bool = true) -> void:
	if prof and has_clip: counts["clipped"] = counts.get("clipped", 0) + 1
	if has_clip:
		for cp in clips:
			for r in Geometry2D.intersect_polygons(poly, cp):
				_emit(r, c, contour)
	else:
		_emit(poly, c, contour)

func fill(color = null, contour: bool = true) -> void:
	var c: Color = _col(fill_c if color == null else color)
	if c.a <= 0.003:
		return
	var a := _all()
	for p in a[0]:
		if p.size() >= 3:
			_paint(p, c, contour)

func stroke(color = null, width: float = -1.0) -> void:
	var c: Color = _col(stroke_c if color == null else color)
	if c.a <= 0.003:
		return
	var w := maxf((lw if width < 0.0 else width) * _xs() * 0.5, px * 0.35)
	var a := _all()
	var subs: Array = a[0]
	var cl: Array = a[1]
	for i in subs.size():
		var pl: PackedVector2Array = subs[i]
		if cl[i]:
			# split a closed loop into two open halves so no polygon has a hole
			var n := pl.size()
			var h := n / 2
			_stroke_open(pl.slice(0, h + 1), w, c)
			var b := pl.slice(h)
			b.append(pl[0])
			_stroke_open(b, w, c)
		else:
			_stroke_open(pl, w, c)

func _stroke_open(pl: PackedVector2Array, w: float, c: Color) -> void:
	if prof: counts["stroke"] = counts.get("stroke", 0) + 1
	if pl.size() < 2:
		return
	var polys := Geometry2D.offset_polyline(pl, w, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)
	if polys.size() == 1:
		_paint(polys[0], c)
		return
	var cw0 := Geometry2D.is_polygon_clockwise(polys[0])
	for p in polys:
		if Geometry2D.is_polygon_clockwise(p) == cw0:
			_paint(p, c)

func clip() -> void:
	if prof: counts["clip"] = counts.get("clip", 0) + 1
	var a := _all()
	var out: Array = []
	for p in a[0]:
		if p.size() < 3:
			continue
		if has_clip:
			for cp in clips:
				for r in Geometry2D.intersect_polygons(p, cp):
					out.append(r)
		else:
			out.append(p)
	clips = out
	has_clip = true

func fill_rect(x: float, y: float, w: float, h: float, color = null) -> void:
	var keep := [_subs, _closed, _cur]
	_subs = []; _closed = []; _cur = PackedVector2Array()
	rect(x, y, w, h)
	fill(color)
	_subs = keep[0]; _closed = keep[1]; _cur = keep[2]

func stroke_rect(x: float, y: float, w: float, h: float, color = null, width: float = -1.0) -> void:
	var keep := [_subs, _closed, _cur]
	_subs = []; _closed = []; _cur = PackedVector2Array()
	rect(x, y, w, h)
	stroke(color, width)
	_subs = keep[0]; _closed = keep[1]; _cur = keep[2]

func lin_grad(x0: float, y0: float, x1: float, y1: float, c0: Color, c1: Color) -> void:
	grad = {"a": xf * Vector2(x0, y0), "b": xf * Vector2(x1, y1), "c0": c0, "c1": c1}

func no_grad() -> void:
	grad = null

## Soft radial glow (canvas radial gradient from col to transparent).
func glow(x: float, y: float, r: float, col: Color, a: float) -> void:
	var k := clampf(a, 0.0, 1.0) * alpha * col.a
	if k <= 0.003 or r <= 0.0:
		return
	RenderingServer.canvas_item_add_set_transform(rid, xf)
	RenderingServer.canvas_item_add_texture_rect(rid, Rect2(x - r, y - r, r * 2, r * 2), glow_tex().get_rid(), false, Color(col.r, col.g, col.b, k))
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)

func text(s: String, x: float, y: float, size: float, color: Color, center: bool = true) -> void:
	var f := font()
	var c := _col(color)
	if c.a <= 0.003:
		return
	var fs := maxi(1, int(round(size)))
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if center else 0.0
	ci.draw_set_transform_matrix(xf)
	ci.draw_string(f, Vector2(x - w * 0.5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
