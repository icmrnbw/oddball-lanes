extends Node
## Frame cache (autoload "Frames").
## Drawing a character procedurally costs a few ms, so each (character, level,
## size) is baked once into atlas pages: every animation frame is rendered with
## the sticker shader into a SubViewport that is never cleared, and units then
## just draw a region of that page. No GPU readback is needed.

const PAGE := 2048
const ANIMS := {
	"idle": {"n": 16, "loop": 2.0},
	"walk": {"n": 10},
	"attack": {"n": 14},
	"hit": {"n": 7},
	"death": {"n": 12},
	"fuse": {"n": 14},
}
const ORDER := ["idle", "walk", "attack", "hit", "death", "fuse"]
const WALK_LOOP := {"tort": 0.75, "frog": 0.45, "bees": 0.9, "moth": 0.64, "witch": 3.1416}
const STICKER := preload("res://shaders/sticker.gdshader")
## Cells are drawn when the frame renders, not when they are queued, so the
## per-frame limit is a count of cells, adapted to how long frames take.
const MAX_CELLS := 4
const SIZES := [36, 56]       # few bake sizes, so cards and board share frames
var max_r := 56

class Combo:
	var key := ""
	var id := ""
	var lv := 1
	var r := 24.0
	var size := Vector2i.ZERO
	var origin := Vector2.ZERO     # body origin inside a cell
	var page := -1
	var cells := {}                # anim -> Array[Vector2i] (cell top-left in page)
	var ready := {}                # anim -> Array[bool]
	var used := 0                  # frame counter for LRU
	var pending := 0
	var queued := {}               # anim -> true once its frames are queued

class Page:
	var vp: SubViewport
	var shelf_x := 0
	var shelf_y := 0
	var shelf_h := 0
	var combos := 0

var _pages: Array[Page] = []
var _combos := {}
var _queue: Array = []        # [combo, anim, idx], idle frames first
var _queue_lo: Array = []     # other animations
var _frame := 0
var _baking: Array = []       # nodes rendered this frame

func walk_loop(id: String) -> float:
	return WALK_LOOP.get(id, 0.6)

func get_combo(id: String, lv: int, r: float) -> Combo:
	var rb := max_r
	for s0 in SIZES:
		if r <= s0 and s0 <= max_r:
			rb = s0
			break
	if r > max_r: rb = max_r
	elif r > SIZES[-1]: rb = clampi(int(round(r / 2.0)) * 2, 12, max_r)
	var key := "%s|%d|%d" % [id, lv, rb]
	if _combos.has(key):
		var c0: Combo = _combos[key]
		c0.used = _frame
		return c0
	var c := Combo.new()
	c.key = key; c.id = id; c.lv = lv; c.r = rb; c.used = _frame
	var m := maxf(2.0, rb * 0.1) * 2.0 + 3.0
	c.size = Vector2i(ceili(3.9 * rb + 2.0 * m), ceili(3.7 * rb + 2.0 * m))
	c.origin = Vector2(1.6 * rb + m, 2.45 * rb + m)
	_place(c)
	_combos[key] = c
	for a in ORDER:
		var n: int = ANIMS[a].n
		var arr: Array[bool] = []
		arr.resize(n); arr.fill(false)
		c.ready[a] = arr
	# the first idle frame goes to the front so the unit shows up right away;
	# other animations are baked only when something asks for them
	_queue.push_front([c, "idle", 0])
	c.pending += 1
	for i in range(1, ANIMS.idle.n):
		_queue.append([c, "idle", i])
		c.pending += 1
	c.queued["idle"] = true
	return c

## Queue the frames of one animation (or all of them) for baking.
func want(c: Combo, anim: String = "") -> void:
	for a in ([anim] if anim != "" else ORDER):
		if c.queued.has(a): continue
		c.queued[a] = true
		for i in ANIMS[a].n:
			_queue_lo.append([c, a, i])
			c.pending += 1

func _place(c: Combo) -> void:
	var total := 0
	for a in ORDER: total += ANIMS[a].n
	var pg: Page = null
	var pi := -1
	for i in _pages.size():
		if _pages[i].vp != null and _fits(_pages[i], c, total):
			pg = _pages[i]; pi = i; break
	if pg == null:
		_evict()
		pg = _new_page()
		pi = _pages.find(pg)
	c.page = pi
	pg.combos += 1
	for a in ORDER:
		var list: Array[Vector2i] = []
		for i in ANIMS[a].n:
			if pg.shelf_x + c.size.x > PAGE:
				pg.shelf_x = 0; pg.shelf_y += pg.shelf_h; pg.shelf_h = 0
			list.append(Vector2i(pg.shelf_x, pg.shelf_y))
			pg.shelf_x += c.size.x
			pg.shelf_h = maxi(pg.shelf_h, c.size.y)
		c.cells[a] = list

func _fits(pg: Page, c: Combo, total: int) -> bool:
	var x := pg.shelf_x
	var y := pg.shelf_y
	var h := pg.shelf_h
	for i in total:
		if x + c.size.x > PAGE:
			x = 0; y += h; h = 0
		x += c.size.x
		h = maxi(h, c.size.y)
	return y + h <= PAGE

func _new_page() -> Page:
	var pg := Page.new()
	var vp := SubViewport.new()
	vp.size = Vector2i(PAGE, PAGE)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(vp)
	pg.vp = vp
	for i in _pages.size():
		if _pages[i].vp == null:
			_pages[i] = pg
			return pg
	_pages.append(pg)
	return pg

## Drop every cached character that has not been used for a while.
func purge(keep_frames: int = 600) -> void:
	var drop: Array = []
	for k in _combos:
		var c: Combo = _combos[k]
		if _frame - c.used > keep_frames:
			drop.append(k)
	for k in drop:
		_combos.erase(k)
	_queue = _queue.filter(func(q): return _combos.has((q[0] as Combo).key))
	_queue_lo = _queue_lo.filter(func(q): return _combos.has((q[0] as Combo).key))
	var alive := {}
	for k in _combos: alive[(_combos[k] as Combo).page] = true
	for i in _pages.size():
		var pg: Page = _pages[i]
		if pg != null and pg.vp != null and not alive.has(i):
			pg.vp.queue_free()
			pg.vp = null

func _evict() -> void:
	var live := 0
	for pg in _pages: if pg.vp != null: live += 1
	if live < 6:
		return
	# too many pages: forget everything not used in the last few seconds
	purge(120)

func texture(c: Combo) -> Texture2D:
	if c.page < 0 or c.page >= _pages.size() or _pages[c.page].vp == null:
		return null
	return _pages[c.page].vp.get_texture()

## Returns the cell for an animation frame, falling back to the nearest baked one.
func cell(c: Combo, anim: String, idx: int) -> Vector2i:
	c.used = _frame
	var rd: Array = c.ready.get(anim, [])
	var cl: Array = c.cells.get(anim, [])
	if rd.is_empty():
		return Vector2i(-1, -1)
	if not c.queued.has(anim):
		want(c, anim)
	idx = clampi(idx, 0, rd.size() - 1)
	if rd[idx]:
		return cl[idx]
	for d in rd.size():
		for j in [idx - d, idx + d]:
			if j >= 0 and j < rd.size() and rd[j]:
				return cl[j]
	if anim != "idle":
		return cell(c, "idle", 0)
	return Vector2i(-1, -1)

func frame_index(c: Combo, anim: String, p: float, t: float) -> int:
	var n: int = ANIMS[anim].n
	match anim:
		"idle":
			return int(floor(fposmod(t, 2.0) / 2.0 * n)) % n
		"walk":
			var L := walk_loop(c.id)
			return int(floor(fposmod(t, L) / L * n)) % n
		"death":
			return clampi(int(p * n), 0, n - 1)
		_:
			return clampi(int(round(p * (n - 1))), 0, n - 1)

func is_ready(c: Combo) -> bool:
	return c.pending <= 0

func _bake_params(c: Combo, anim: String, i: int) -> Array:
	var n: int = ANIMS[anim].n
	var t := 1.0
	var p := 0.0
	match anim:
		"idle": t = 1.0 + i * 2.0 / n
		"walk": t = 1.0 + i * walk_loop(c.id) / n
		"death": p = float(i) / n
		_: p = float(i) / (n - 1)
	return [t, p]

var _cells_per_frame := 1

func _process(d: float) -> void:
	_frame += 1
	for nd in _baking:
		nd.queue_free()
	_baking.clear()
	if _queue.is_empty() and _queue_lo.is_empty():
		return
	# slow frames -> fewer cells next time; fast frames -> a few more
	if d > 1.0 / 40.0: _cells_per_frame = 1
	elif d < 1.0 / 55.0: _cells_per_frame = mini(MAX_CELLS, _cells_per_frame + 1)
	var touched := {}
	var done := 0
	while done < _cells_per_frame and not (_queue.is_empty() and _queue_lo.is_empty()):
		var q: Array = _queue.pop_front() if not _queue.is_empty() else _queue_lo.pop_front()
		var c: Combo = q[0]
		var anim: String = q[1]
		var i: int = q[2]
		if not _combos.has(c.key):
			continue
		var tp := _bake_params(c, anim, i)
		var cellpos: Vector2i = c.cells[anim][i]
		var node := BakeCell.new()
		node.setup(c.id, c.lv, c.r, anim, tp[1], tp[0])
		node.position = Vector2(cellpos) + c.origin
		var pg: Page = _pages[c.page]
		pg.vp.add_child(node)
		node.draw_now()
		_baking.append(node)
		c.ready[anim][i] = true
		c.pending -= 1
		touched[c.page] = true
		done += 1
	for pi in touched:
		(_pages[pi] as Page).vp.render_target_update_mode = SubViewport.UPDATE_ONCE

class BakeCell extends Node2D:
	var id := ""
	var lv := 1
	var r := 24.0
	var anim := "idle"
	var p := 0.0
	var t := 0.0
	var P: Dictionary
	var body: Node2D
	func setup(_id: String, _lv: int, _r: float, _anim: String, _p: float, _t: float) -> void:
		id = _id; lv = _lv; r = _r; anim = _anim; p = _p; t = _t
		P = Critters.pose(anim, p, t, id)
		P.lv = lv - 1 if (anim == "fuse" and p < 0.5 and lv > 1) else lv
	func draw_now() -> void:
		var g := CanvasGroup.new()
		var m := ShaderMaterial.new()
		m.shader = STICKER
		var w := maxf(1.5, r * 0.1)
		m.set_shader_parameter("edge", w)
		var fl := 0.0
		if P.hurt > 0.0:
			fl = (0.25 + 0.4 * P.hurt * (1.0 - p)) if anim == "death" else P.hurt * 0.75
		m.set_shader_parameter("flash", fl)
		g.material = m
		g.fit_margin = w * 3.0 + 3.0
		g.clear_margin = w * 3.0 + 3.0
		add_child(g)
		body = BodyDraw.new()
		body.cell = self
		g.add_child(body)

class BodyDraw extends Node2D:
	var cell
	var cv := Cv.new()
	func _draw() -> void:
		var P: Dictionary = cell.P
		var r: float = cell.r
		cv.bind(self)
		cv.px = 1.0
		Critters.LW = maxf(1.4, r * 0.085)
		var full: bool = cell.anim == "hit" or cell.anim == "death" or cell.anim == "fuse"
		var k := 1.0 if full else 0.28
		P.lean = P.rot * (1.0 - k) * 0.9
		P.by = maxf(-0.04, (1.0 - P.sy) * (1.0 - k) * 0.6)
		cv.translate(P.ox * r, P.oy * r + r)
		cv.rotate(P.rot * k)
		cv.scale(1.0 + (P.sx - 1.0) * k, 1.0 + (P.sy - 1.0) * k)
		cv.translate(0, -r)
		Critters.draw_body(cv, cell.id, r, P)
