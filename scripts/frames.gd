extends Node
## Frame cache (autoload "Frames").
## Drawing a character procedurally costs a few ms, so each (character, level,
## size) is baked once per animation frame. A few cells per engine frame are
## drawn with the sticker shader into a small bake viewport; a few frames later
## (when the GPU is long done with it) that viewport is read back, every cell is
## trimmed to its visible pixels and kept as a small texture.
## Earlier builds kept whole 2048x2048 viewports as atlases instead. Each one
## cost ~53 MB of video memory (colour, depth and the CanvasGroup back buffer),
## one per character, which a phone cannot afford for a full board.

const ANIMS := {
	"idle": {"n": 16, "loop": 2.0},
	"walk": {"n": 10},
	"attack": {"n": 14},
	"hit": {"n": 7},
	"death": {"n": 12},
	"fuse": {"n": 14},
}
const ORDER := ["idle", "walk", "attack", "hit", "death", "fuse"]
## Length of the baked walk loop; must match the walk cycle in Critters.pose().
const WALK_LOOP := {"tort": 0.75, "frog": 0.45, "bees": 0.9, "moth": 0.64, "witch": 3.1416,
	"courier": 0.42, "biker": 0.5, "hacker": 0.62, "pyro": 0.72, "drone": 0.4}
const STICKER := preload("res://shaders/sticker.gdshader")
## Cells are drawn when the frame renders, not when they are queued, so the
## per-frame limit is a count of cells, adapted to how long frames take.
const MAX_CELLS := 4
const SIZES := [36, 50]       # few bake sizes, so cards and board share frames
const RING := 4               # bake viewports in rotation
const READ_AFTER := 3         # engine frames between drawing a bake and reading it back
const BUDGET := 96 * 1048576  # bytes of baked frames before idle characters are dropped
var max_r := 50

class Combo:
	var key := ""
	var id := ""
	var lv := 1
	var r := 24.0
	var size := Vector2i.ZERO      # bake cell size
	var origin := Vector2.ZERO     # body origin inside a cell
	var frames := {}               # anim -> Array of [Texture2D or null, Vector2 offset in the cell]
	var ready := {}                # anim -> Array[bool]
	var queued := {}               # anim -> true once its frames are queued
	var used := 0                  # frame counter for LRU
	var pending := 0
	var bytes := 0

class Bake:
	var vp: SubViewport
	var cells: Array = []          # [combo, anim, idx, slot position]
	var nodes: Array = []          # BakeCell nodes drawn into vp
	var drawn := -1                # engine frame the cells were drawn in

var _combos := {}
var _queue_first: Array = []  # [combo, anim, idx]: the first idle frame of each fighter
var _queue: Array = []        # the rest of the idle frames
var _queue_lo: Array = []     # other animations
var _frame := 0
var _ring: Array[Bake] = []
var _slot := Vector2i.ZERO    # size of one cell slot in the bake viewports
var _bytes := 0
var _cells_per_frame := 1

func walk_loop(id: String) -> float:
	return WALK_LOOP.get(id, 0.6)

static func cell_size(rb: float) -> Vector2i:
	var m := maxf(2.0, rb * 0.1) * 2.0 + 3.0
	return Vector2i(ceili(3.9 * rb + 2.0 * m), ceili(3.7 * rb + 2.0 * m))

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
	c.size = cell_size(rb)
	c.origin = Vector2(1.6 * rb + m, 2.45 * rb + m)
	_combos[key] = c
	for a in ORDER:
		var n: int = ANIMS[a].n
		var arr: Array[bool] = []
		arr.resize(n); arr.fill(false)
		c.ready[a] = arr
		var fr: Array = []
		fr.resize(n)
		c.frames[a] = fr
	# first idle frames go ahead of everything, in the order they were asked for,
	# so the fighters at the top of a list show up right away;
	# other animations are baked only when something asks for them
	_queue_first.append([c, "idle", 0])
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

## Drop every cached character that has not been used for a while.
func purge(keep_frames: int = 600) -> void:
	var drop: Array = []
	for k in _combos:
		var c: Combo = _combos[k]
		if _frame - c.used > keep_frames:
			drop.append(k)
	for k in drop:
		_bytes -= (_combos[k] as Combo).bytes
		_combos.erase(k)
	_queue_first = _queue_first.filter(func(q): return _combos.has((q[0] as Combo).key))
	_queue = _queue.filter(func(q): return _combos.has((q[0] as Combo).key))
	_queue_lo = _queue_lo.filter(func(q): return _combos.has((q[0] as Combo).key))

## Returns [texture, offset in the cell] for an animation frame, falling back to
## the nearest baked one, or [] while nothing is baked yet.
func frame(c: Combo, anim: String, idx: int) -> Array:
	c.used = _frame
	var rd: Array = c.ready.get(anim, [])
	if rd.is_empty():
		return []
	if not c.queued.has(anim):
		want(c, anim)
	idx = clampi(idx, 0, rd.size() - 1)
	var fr: Array = c.frames[anim]
	if rd[idx]:
		return fr[idx]
	for d in rd.size():
		for j in [idx - d, idx + d]:
			if j >= 0 and j < rd.size() and rd[j]:
				return fr[j]
	if anim != "idle":
		return frame(c, "idle", 0)
	return []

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

## Bytes of baked frames currently held.
func memory() -> int:
	return _bytes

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

func _ensure_ring() -> void:
	var need := cell_size(max_r)
	if not _ring.is_empty() and _slot.x >= need.x and _slot.y >= need.y:
		return
	for b in _ring:
		for nd in b.nodes: nd.queue_free()
		b.vp.queue_free()
		# cells that were waiting in an old viewport get baked again
		for q in b.cells:
			var c: Combo = q[0]
			_queue.push_front([c, q[1], q[2]])
	_ring.clear()
	_slot = need
	for i in RING:
		var b := Bake.new()
		var vp := SubViewport.new()
		vp.size = Vector2i(_slot.x * MAX_CELLS, _slot.y)
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
		add_child(vp)
		b.vp = vp
		_ring.append(b)

func _idle() -> bool:
	return _queue_first.is_empty() and _queue.is_empty() and _queue_lo.is_empty()

func _process(d: float) -> void:
	_frame += 1
	if _ring.is_empty() and _idle():
		return
	_ensure_ring()
	for b in _ring:
		# drawn last frame and rendered since: the nodes are no longer needed
		if b.drawn >= 0 and _frame - b.drawn >= 1 and not b.nodes.is_empty():
			for nd in b.nodes: nd.queue_free()
			b.nodes.clear()
		if b.drawn >= 0 and _frame - b.drawn >= READ_AFTER and not b.cells.is_empty():
			_read_back(b)
	if _bytes > BUDGET:
		purge(120)
	if _idle():
		return
	var free: Bake = null
	for b in _ring:
		if b.cells.is_empty() and b.nodes.is_empty():
			free = b
			break
	if free == null:
		return
	# slow frames -> fewer cells next time; fast frames -> a few more
	if d > 1.0 / 40.0: _cells_per_frame = 1
	elif d < 1.0 / 55.0: _cells_per_frame = mini(MAX_CELLS, _cells_per_frame + 1)
	while free.cells.size() < _cells_per_frame and not _idle():
		var src := _queue_first if not _queue_first.is_empty() else (_queue if not _queue.is_empty() else _queue_lo)
		var q: Array = src.pop_front()
		var c: Combo = q[0]
		var anim: String = q[1]
		var i: int = q[2]
		if not _combos.has(c.key) or c.ready[anim][i]:
			continue
		var slot := Vector2i(free.cells.size() * _slot.x, 0)
		var tp := _bake_params(c, anim, i)
		var node := BakeCell.new()
		node.setup(c.id, c.lv, c.r, anim, tp[1], tp[0])
		node.position = Vector2(slot) + c.origin
		free.vp.add_child(node)
		node.draw_now()
		free.nodes.append(node)
		free.cells.append([c, anim, i, slot])
	if not free.cells.is_empty():
		free.drawn = _frame
		free.vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func _read_back(b: Bake) -> void:
	var img := b.vp.get_texture().get_image()
	for q in b.cells:
		var c: Combo = q[0]
		var anim: String = q[1]
		var i: int = q[2]
		var slot: Vector2i = q[3]
		if not _combos.has(c.key) or img == null:
			if _combos.has(c.key): _queue.append([c, anim, i])
			continue
		var cell := Rect2i(slot, c.size).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		var sub := img.get_region(cell)
		var used := sub.get_used_rect()
		var entry: Array = [null, Vector2.ZERO]
		if used.size.x > 0 and used.size.y > 0:
			# one transparent pixel around the trimmed frame keeps the edges clean when filtered
			used = used.grow(1).intersection(Rect2i(Vector2i.ZERO, sub.get_size()))
			var tex := ImageTexture.create_from_image(sub.get_region(used))
			entry = [tex, Vector2(used.position)]
			var nb := used.size.x * used.size.y * 4
			c.bytes += nb
			_bytes += nb
		c.frames[anim][i] = entry
		c.ready[anim][i] = true
		c.pending -= 1
	b.cells.clear()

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
