class_name Critters
extends RefCounted
## Oddball Lanes character renderer: 8 characters x 3 tiers, posed by a shared
## part-based animation system. Ported 1:1 from the HTML prototype (critters.js).
## Origin = body centre, feet at y = r, facing +x.

const INK := Color("#1d1a2b")
const GOLD := Color("#f2c14e")
const IDS := ["golem", "frog", "owl", "tort", "witch", "bees", "cactus", "moth", "courier", "biker", "hacker", "coach", "paparazzi", "lineman", "pyro"]
const DUR := {"attack": 0.9, "hit": 0.45, "death": 1.0, "fuse": 1.2}
const ROLE := {"golem": "Танк со щитом", "frog": "Быстрый боец", "owl": "Снайпер", "tort": "Артиллерия по площади", "witch": "Лекарь", "bees": "Толпа", "cactus": "Якорь линии", "moth": "Проклятия", "courier": "Ныряльщик в тыл", "biker": "Таран", "hacker": "Призыв дронов", "coach": "Поддержка", "paparazzi": "Оглушение", "lineman": "Цепная молния", "pyro": "Подрывник", "drone": "Призванный"}
const NAME := {"golem": "Патрульный", "frog": "Ронин-2000", "owl": "Стрелок пустоши", "tort": "Панк с усилителем", "witch": "Кристальная гуру", "bees": "Зомби-хулиганы", "cactus": "Робот-автомат", "moth": "Безумный учёный", "courier": "Курьер-паркурщик", "biker": "Байкер", "hacker": "Хакер", "coach": "Физрук", "paparazzi": "Папарацци", "lineman": "Электрик", "pyro": "Дед-пиротехник", "drone": "Дрон"}

static var LW := 2.0

# ---------------- helpers ----------------
static func sh(c: Color, k: float) -> Color:
	if k > 0.0:
		return Color(c.r + (1.0 - c.r) * k, c.g + (1.0 - c.g) * k, c.b + (1.0 - c.b) * k, c.a)
	return Color(c.r * (1.0 + k), c.g * (1.0 + k), c.b * (1.0 + k), c.a)

static func rgba(r: int, g: int, b: int, a: float) -> Color:
	return Color(r / 255.0, g / 255.0, b / 255.0, a)

static func eo(x: float) -> float: return 1.0 - pow(1.0 - x, 3.0)
static func eio(x: float) -> float: return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) / 2.0
static func back(x: float) -> float:
	var k := 1.9
	return 1.0 + (k + 1.0) * pow(x - 1.0, 3.0) + k * pow(x - 1.0, 2.0)

## Idle loop phase 0..1. The frame cache bakes idle as one 2 s loop, so timed
## idle gestures run on this phase and loop without a jump.
static func idle_u(P: Dictionary) -> float:
	return fposmod(P.t, 2.0) / 2.0

## Gesture envelope: 0 before a, eases up to 1 by b, holds to c, back to 0 by d.
static func env(u: float, a: float, b: float, c: float, d: float) -> float:
	if u <= a or u >= d: return 0.0
	if u < b: return eio((u - a) / (b - a))
	if u <= c: return 1.0
	return 1.0 - eio((u - c) / (d - c))

## Shaded form: flat cel fill, one hard shadow tone (offset light shape), specular, ink outline.
static func form(c: Cv, build: Callable, base: Color, x: float, y: float, s: float, o: Dictionary = {}) -> void:
	var d: float = s * o.get("sd", 0.17)
	var has_line: bool = o.get("line", true)
	c.save()
	build.call()
	c.fill(o.get("shade", sh(base, -0.28)), not has_line)
	c.clip()
	c.save(); c.translate(-d * 0.55, -d * 0.85); build.call(); c.fill(base); c.restore()
	c.restore()
	if o.get("spec", true):
		c.save(); build.call(); c.clip()
		c.begin(); c.oval_path(x - s * 0.42, y - s * 0.5, s * 0.13, s * 0.075, -0.6); c.fill(Color(1, 1, 1, 0.7))
		c.begin(); c.circle(x - s * 0.2, y - s * 0.62, s * 0.04); c.fill(Color(1, 1, 1, 0.7))
		c.restore()
	if has_line:
		build.call()
		c.stroke(INK, o.get("lw", LW))

static func E(c: Cv, cx: float, cy: float, rx: float, ry: float, rot: float = 0.0) -> Callable:
	return func(): c.begin(); c.oval_path(cx, cy, rx, ry, rot)

static func oval(c: Cv, x: float, y: float, rx: float, ry: float, base: Color, rot: float = 0.0, o: Dictionary = {}) -> void:
	form(c, E(c, x, y, rx, ry, rot), base, x, y, maxf(rx, ry), o)

static func line(c: Cv, w: float, col: Color, fn: Callable) -> void:
	c.begin(); fn.call()
	c.stroke(INK, w + LW * 2.0)
	c.stroke(col, w)

static func dot(c: Cv, x: float, y: float, rad: float, col: Color) -> void:
	c.begin(); c.circle(x, y, rad); c.fill(col)

static func eyes(c: Cv, pts: Array, s: float, P: Dictionary, o: Dictionary = {}) -> void:
	for pt in pts:
		var x: float = pt[0]
		var y: float = pt[1]
		if P.hurt > 0.35:
			c.begin(); c.move(x - s * 0.7, y - s * 0.5); c.line_to(x + s * 0.2, y); c.line_to(x - s * 0.7, y + s * 0.5); c.stroke(INK, LW * 1.3)
			continue
		if P.blink:
			c.begin(); c.move(x - s * 0.8, y); c.quad(x, y + s * 0.45, x + s * 0.8, y); c.stroke(INK, LW * 1.2)
			continue
		c.begin(); c.oval_path(x, y, s * 0.85, s); c.fill(Color.WHITE); c.stroke(INK, LW * 0.9)
		var px := x + s * 0.28
		var py := y + s * 0.08
		var iris = o.get("iris", null)
		c.begin(); c.oval_path(px, py, s * 0.5, s * 0.6); c.fill(iris if iris != null else INK)
		if iris != null:
			dot(c, px, py, s * 0.28, INK)
		dot(c, px - s * 0.18, py - s * 0.25, s * 0.17, Color.WHITE)

static func star(c: Cv, x: float, y: float, R: float, n: int, col: Color, soft: bool = false) -> void:
	c.begin()
	for i in n * 2:
		var a := float(i) / (n * 2) * TAU - PI / 2.0
		var rr := R * 0.45 if i % 2 == 1 else R
		if i == 0: c.move(x + cos(a) * rr, y + sin(a) * rr)
		else: c.line_to(x + cos(a) * rr, y + sin(a) * rr)
	c.close()
	c.fill(col)
	if not soft:
		c.stroke(INK, LW * 0.8)

static func foot(P: Dictionary, ph: float) -> float:
	return 0.0 if P.w == null else maxf(0.0, sin(P.w * TAU + ph))

## Two legs; stride and lift set how far each foot travels and rises in the walk.
static func legs(c: Cv, r: float, P: Dictionary, pants: Color, boot: Color, spread: float = 0.17, stride: float = 0.06, lift_k: float = 0.13) -> void:
	for sp in [[-1.0, 0.0], [1.0, PI]]:
		var s: float = sp[0]
		var ph: float = sp[1]
		var lift := foot(P, ph) * lift_k * r
		var lx := s * spread * r + (sin(P.w * TAU + ph) * stride * r if P.w != null else 0.0)
		form(c, func(): c.begin(); c.round_rect(lx - 0.12 * r, 0.3 * r, 0.24 * r, 0.58 * r - lift, 0.06 * r), sh(pants, -0.22) if s < 0 else pants, lx, 0.55 * r, 0.3 * r, {"spec": false})
		form(c, func():
			c.begin(); c.move(lx - 0.14 * r, 0.98 * r - lift); c.line_to(lx - 0.14 * r, 0.8 * r - lift); c.line_to(lx + 0.1 * r, 0.8 * r - lift)
			c.quad(lx + 0.26 * r, 0.84 * r - lift, lx + 0.26 * r, 0.98 * r - lift); c.close(), sh(boot, -0.2) if s < 0 else boot, lx, 0.9 * r, 0.2 * r, {"spec": false})

static func limb(c: Cv, r: float, x0: float, y0: float, x1: float, y1: float, w: float, col: Color, glove: Color, bend: float = 0.18) -> void:
	var mx := (x0 + x1) / 2.0
	var my := (y0 + y1) / 2.0
	var dx := x1 - x0
	var dy := y1 - y0
	var dd := Vector2(dx, dy).length()
	if dd == 0.0: dd = 1.0
	var b := bend * r
	var ex := mx - dy / dd * b
	var ey := my + dx / dd * b
	line(c, w, col, func(): c.move(x0, y0); c.quad(ex, ey, x1, y1))
	oval(c, x1, y1, w * 0.55, w * 0.5, glove, 0.0, {"spec": false, "lw": LW * 0.8})

static func sleeve(c: Cv, r: float, len: float, w: float, col: Color, glove: Color) -> void:
	form(c, func(): c.begin(); c.round_rect(-w / 2.0, -w * 0.3, w, len, w * 0.45), col, 0, len * 0.4, len * 0.5, {"spec": false})
	oval(c, 0, len, w * 0.55, w * 0.55, glove, 0.0, {"spec": false})

static func head(c: Cv, r: float, x: float, y: float, rx: float, ry: float, skin: Color) -> Callable:
	var h := E(c, x, y, rx, ry)
	form(c, h, skin, x, y, maxf(rx, ry))
	return h

static func brow(c: Cv, x: float, y: float, w: float, a: float) -> void:
	line(c, 0.025 * w, INK, func(): c.move(x - w * 0.5, y - w * 0.1 * a); c.line_to(x + w * 0.5, y + w * 0.1 * a))

## Upper-body pivot used by every character (torso lean around the hips).
static func torso_push(c: Cv, r: float, P: Dictionary) -> void:
	c.save(); c.translate(0, 0.32 * r); c.rotate(P.lean); c.translate(0, -0.32 * r + P.by * r)

static func head_push(c: Cv, r: float, P: Dictionary) -> void:
	c.save(); c.translate(0.06 * r, -0.62 * r); c.rotate(P.hr); c.translate(-0.06 * r, 0.62 * r + P.hy * r)

static func zig(c: Cv, x0: float, y0: float, x1: float, y1: float, n: int, amp: float, col: Color, w: float) -> void:
	c.begin(); c.move(x0, y0)
	for i in range(1, n + 1):
		var q := float(i) / n
		var jx := (randf() - 0.5) * amp if i < n else 0.0
		var jy := (randf() - 0.5) * amp if i < n else 0.0
		c.line_to(x0 + (x1 - x0) * q + jx, y0 + (y1 - y0) * q + jy)
	c.stroke(col, w)

static func puff(c: Cv, x: float, y: float, R: float, a: float, col: Color = Color("#e9e4dc")) -> void:
	var k := Color(col.r, col.g, col.b, col.a * a)
	c.begin(); c.circle(x, y, R); c.circle(x + R * 0.7, y + R * 0.2, R * 0.7); c.circle(x - R * 0.6, y + R * 0.25, R * 0.6)
	# union so overlaps do not double the alpha
	var polys: Array = []
	var u := Geometry2D.merge_polygons(_circ(c, x, y, R), _circ(c, x + R * 0.7, y + R * 0.2, R * 0.7))
	for p in u:
		for q in Geometry2D.merge_polygons(p, _circ(c, x - R * 0.6, y + R * 0.25, R * 0.6)):
			polys.append(q)
	c.begin()
	for p in polys:
		if not Geometry2D.is_polygon_clockwise(p) or polys.size() == 1:
			c._paint(p, c._col(k))

static func _circ(c: Cv, x: float, y: float, R: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 20:
		var a := i * TAU / 20.0
		out.append(c.xf * Vector2(x + cos(a) * R, y + sin(a) * R))
	return out

# ---------------- Патрульный / Riot Cop (slot golem) ----------------
static func d_golem(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var arm := Color("#e8ecf1") if lv == 3 else (Color("#34425a") if lv == 2 else Color("#45536a"))
	var dk := sh(arm, -0.35)
	var cloth := Color("#2b2f3a") if lv == 3 else Color("#252a35")
	var lens := Color("#ff4747") if lv == 3 else Color("#9ff6ff")
	var sw: float = -P.act if P.act < 0 else 0.0
	var st: float = P.act if P.act > 0 else 0.0
	var stun := lv >= 2
	legs(c, r, P, cloth, Color("#16171c"), 0.19)
	torso_push(c, r, P)
	# far arm with baton
	c.save(); c.translate(-0.24 * r, -0.38 * r); c.rotate(0.25 + sw * 2.5 - st * 1.6 - P.arm)
	line(c, 0.1 * r, Color("#4a4f5c"), func(): c.move(0, 0.52 * r); c.line_to(0.06 * r, 1.22 * r))
	line(c, 0.03 * r, Color("#8a92a3"), func(): c.move(-0.015 * r, 0.7 * r); c.line_to(0.03 * r, 1.15 * r))
	line(c, 0.13 * r, Color("#2a2a30"), func(): c.move(-0.07 * r, 0.6 * r); c.line_to(0.08 * r, 0.6 * r))
	if stun:
		var a := 0.6 + 0.4 * sin(P.t * 23.0)
		c.glow(0.06 * r, 1.2 * r, 0.28 * r, rgba(120, 220, 255, 0.95), a * (0.5 + sw))
		c.begin()
		for k in 4:
			var yy := 0.9 * r + k * 0.09 * r
			c.move(0.06 * r, yy); c.line_to(0.06 * r + (0.1 if k % 2 == 1 else -0.1) * r, yy + 0.05 * r)
		c.stroke(Color("#e8fbff"), LW * 0.6)
	sleeve(c, r, 0.5 * r, 0.19 * r, dk, Color("#1b1c22"))
	c.restore()
	# torso: armored vest
	var vest := func():
		c.begin(); c.move(-0.36 * r, -0.58 * r); c.quad(0, -0.7 * r, 0.36 * r, -0.58 * r); c.line_to(0.4 * r, 0.3 * r); c.quad(0, 0.4 * r, -0.4 * r, 0.3 * r); c.close()
	form(c, vest, arm, 0, -0.15 * r, 0.6 * r)
	c.save(); vest.call(); c.clip()
	line(c, 0.09 * r, Color("#1b1c22"), func(): c.move(-0.45 * r, 0.18 * r); c.line_to(0.45 * r, 0.18 * r))
	c.fill_rect(-0.45 * r, -0.2 * r, 0.9 * r, 0.07 * r, Color("#ff8a1f") if lv == 3 else dk)
	if lv == 3: c.fill_rect(-0.45 * r, -0.06 * r, 0.9 * r, 0.05 * r, Color("#ff8a1f"))
	c.restore()
	form(c, func(): c.begin(); c.move(0.12 * r, -0.42 * r); c.line_to(0.24 * r, -0.42 * r); c.line_to(0.24 * r, -0.3 * r); c.line_to(0.18 * r, -0.25 * r); c.line_to(0.12 * r, -0.3 * r); c.close(), GOLD, 0.18 * r, -0.35 * r, 0.08 * r, {"spec": false, "lw": LW * 0.7})
	if lv >= 2:
		for s in [-1.0, 1.0]:
			form(c, func(): c.begin(); c.oval_path(s * 0.34 * r, -0.52 * r, 0.17 * r, 0.12 * r, s * 0.3), sh(arm, -0.1), s * 0.34 * r, -0.52 * r, 0.17 * r, {"spec": false})
	head_push(c, r, P)
	# head: helmet + gas mask
	var hx := 0.06 * r
	var hy := -0.88 * r
	form(c, E(c, hx - 0.02 * r, hy - 0.04 * r, 0.3 * r, 0.29 * r), Color("#f2f4f7") if lv == 3 else dk, hx, hy - 0.05 * r, 0.3 * r)
	if lv >= 2:
		c.save(); c.begin(); c.oval_path(hx - 0.02 * r, hy - 0.04 * r, 0.3 * r, 0.29 * r); c.clip(); c.fill_rect(hx - 0.4 * r, hy - 0.05 * r, 0.8 * r, 0.07 * r, rgba(20, 22, 30, 0.85)); c.restore()
	if lv == 3:
		form(c, func(): c.begin(); c.move(hx - 0.22 * r, hy - 0.25 * r); c.quad(hx, hy - 0.52 * r, hx + 0.18 * r, hy - 0.3 * r); c.line_to(hx + 0.1 * r, hy - 0.25 * r); c.quad(hx - 0.02 * r, hy - 0.38 * r, hx - 0.16 * r, hy - 0.2 * r); c.close(), Color("#ff8a1f"), hx, hy - 0.35 * r, 0.2 * r, {"spec": false, "lw": LW * 0.8})
	var mask := func():
		c.begin(); c.move(hx - 0.06 * r, hy - 0.1 * r); c.quad(hx + 0.32 * r, hy - 0.14 * r, hx + 0.33 * r, hy + 0.08 * r); c.quad(hx + 0.3 * r, hy + 0.26 * r, hx + 0.1 * r, hy + 0.27 * r); c.quad(hx - 0.08 * r, hy + 0.2 * r, hx - 0.06 * r, hy - 0.1 * r); c.close()
	form(c, mask, Color("#8d96a3"), hx + 0.14 * r, hy + 0.06 * r, 0.22 * r, {"spec": false})
	var lit := 0.25 if P.hurt > 0.35 else 1.0
	for lx in [hx + 0.05 * r, hx + 0.24 * r]:
		dot(c, lx, hy, 0.065 * r, INK)
		c.glow(lx, hy, 0.13 * r, lens, 0.5 * lit)
		dot(c, lx, hy, 0.045 * r, Color("#4a5260") if lit < 1.0 else lens)
		dot(c, lx - 0.015 * r, hy - 0.015 * r, 0.014 * r, Color.WHITE)
	form(c, func(): c.begin(); c.round_rect(hx + 0.18 * r, hy + 0.12 * r, 0.17 * r, 0.14 * r, 0.05 * r), Color("#3a3f4a"), hx + 0.26 * r, hy + 0.19 * r, 0.1 * r, {"spec": false, "lw": LW * 0.8})
	for k in 3:
		c.begin(); c.move(hx + 0.22 * r + k * 0.04 * r, hy + 0.14 * r); c.line_to(hx + 0.22 * r + k * 0.04 * r, hy + 0.24 * r); c.stroke(Color("#22252d"), LW * 0.5)
	c.restore()
	# near arm + riot shield
	var push := st * 0.14 * r - sw * 0.05 * r
	var sx: float = 0.42 * r + push + P.arm * 0.04 * r
	var sy: float = -0.72 * r + absf(P.arm) * 0.05 * r - st * 0.04 * r
	var sw2 := 0.5 * r if lv == 3 else 0.42 * r
	var sh2 := 1.62 * r if lv == 3 else 1.45 * r
	limb(c, r, 0.24 * r, -0.4 * r, sx + 0.08 * r, sy + sh2 * 0.42, 0.19 * r, arm, Color("#1b1c22"), -0.12)
	var sp := func(): c.begin(); c.round_rect(sx, sy, sw2, sh2, 0.12 * r)
	if lv == 1:
		sp.call(); c.fill(rgba(185, 225, 255, 0.42))
		c.save(); sp.call(); c.clip()
		c.begin(); c.move(sx + 0.06 * r, sy); c.line_to(sx + 0.16 * r, sy); c.line_to(sx + 0.04 * r, sy + sh2); c.line_to(sx - 0.06 * r, sy + sh2); c.fill(Color(1, 1, 1, 0.5))
		c.fill_rect(sx, sy + 0.35 * r, sw2, 0.07 * r, rgba(20, 30, 50, 0.55))
		c.restore()
		sp.call(); c.stroke(INK, LW)
	else:
		form(c, sp, Color("#eef1f5") if lv == 3 else Color("#2d3647"), sx + sw2 / 2.0, sy + sh2 / 2.0, 0.8 * r)
		c.save(); sp.call(); c.clip()
		c.begin(); c.round_rect(sx + 0.07 * r, sy + 0.12 * r, sw2 - 0.14 * r, 0.3 * r, 0.06 * r); c.fill(rgba(185, 225, 255, 0.55)); c.stroke(INK, LW * 0.7)
		c.fill_rect(sx, sy + 0.62 * r, sw2, 0.1 * r, Color("#ff8a1f") if lv == 3 else Color("#f2c14e"))
		for ab in [[0.07, 0.15], [sw2 / r - 0.07, 0.15], [0.07, sh2 / r - 0.12], [sw2 / r - 0.07, sh2 / r - 0.12]]:
			dot(c, sx + ab[0] * r, sy + ab[1] * r, 0.025 * r, Color("#9aa3ad"))
		c.restore()
	c.restore()

# ---------------- Ронин-2000 (slot frog) ----------------
static func ronin_ang(P: Dictionary) -> float:
	var G: float = -1.25 + P.arm * 0.25 + sin(P.t * 1.6) * 0.04
	var p = P.ap
	if p == null:
		return -0.7 if P.w != null else G
	if p < 0.42: return lerpf(G, 1.05, eio(p / 0.42))
	if p < 0.54: return lerpf(1.05, -2.25, eo((p - 0.42) / 0.12))
	if p < 0.7: return -2.25 - sin((p - 0.54) / 0.16 * PI) * 0.12
	if p < 0.8: return lerpf(-2.25, -0.55, eo((p - 0.7) / 0.1))
	return lerpf(-0.55, G, eio((p - 0.8) / 0.2))

static func d_frog(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var suit := Color("#1a1a24") if lv == 3 else (Color("#2b2350") if lv == 2 else Color("#3b3f66"))
	var neon := Color("#ff3df2") if lv == 3 else (Color("#33f0ff") if lv == 2 else Color("#9be8ff"))
	var skin := Color("#e2b48c")
	var st: float = P.act if P.act > 0 else 0.0
	var lean := 0.12 if P.w != null else 0.0
	c.rotate(lean)
	# scarf tails
	var sf: float = sin(P.t * 5.0) * 0.06 * r + (0.1 * r if P.w != null else 0.0)
	line(c, 0.08 * r, Color("#ff3df2") if lv == 3 else Color("#e0443e"), func(): c.move(-0.12 * r, -0.62 * r); c.quad(-0.4 * r, -0.5 * r + sf, -0.5 * r, -0.15 * r + sf * 1.5))
	# sheath on back
	if lv >= 2: line(c, 0.08 * r, Color("#111111"), func(): c.move(-0.4 * r, 0.05 * r); c.line_to(0.2 * r, -0.7 * r))
	# legs with roller skates
	for sp in [[-1.0, 0.0], [1.0, PI]]:
		var s: float = sp[0]
		var ph: float = sp[1]
		var lx: float = s * 0.16 * r + (sin(P.w * TAU + ph) * 0.14 * r if P.w != null else 0.0)
		form(c, func(): c.begin(); c.round_rect(lx - 0.11 * r, 0.28 * r, 0.22 * r, 0.52 * r, 0.06 * r), sh(suit, -0.25) if s < 0 else suit, lx, 0.5 * r, 0.3 * r, {"spec": false})
		form(c, func(): c.begin(); c.round_rect(lx - 0.15 * r, 0.74 * r, 0.34 * r, 0.15 * r, 0.05 * r), Color("#f2f2f2") if lv == 3 else Color("#f2c14e"), lx, 0.8 * r, 0.2 * r, {"spec": false, "lw": LW * 0.8})
		for k in [-0.08, 0.12]:
			c.begin(); c.circle(lx + k * r, 0.93 * r, 0.05 * r); c.fill(neon); c.stroke(INK, LW * 0.7)
	torso_push(c, r, P)
	# torso: short jacket with kimono collar
	var tor := func(): c.begin(); c.move(-0.3 * r, -0.6 * r); c.line_to(0.3 * r, -0.6 * r); c.line_to(0.34 * r, 0.32 * r); c.line_to(-0.34 * r, 0.32 * r); c.close()
	form(c, tor, suit, 0, -0.15 * r, 0.55 * r)
	c.save(); tor.call(); c.clip()
	c.begin(); c.move(-0.25 * r, -0.6 * r); c.line_to(0.12 * r, 0.0); c.move(0.25 * r, -0.6 * r); c.line_to(0.04 * r, -0.3 * r); c.stroke(neon, 0.05 * r)
	c.fill_rect(-0.4 * r, 0.04 * r, 0.8 * r, 0.1 * r, Color("#111111"))
	if lv == 3: c.fill_rect(-0.06 * r, 0.02 * r, 0.12 * r, 0.14 * r, GOLD)
	c.restore()
	if lv >= 2:
		for s in [-1.0, 1.0]:
			form(c, func(): c.begin(); c.round_rect(s * 0.3 * r - 0.14 * r, -0.66 * r, 0.28 * r, 0.2 * r, 0.05 * r), Color("#2a2a36") if lv == 3 else Color("#4a3f80"), s * 0.3 * r, -0.56 * r, 0.15 * r, {"spec": false})
	head_push(c, r, P)
	# head + topknot + Y2K visor
	var hx := 0.06 * r
	var hy := -0.86 * r
	head(c, r, hx, hy, 0.23 * r, 0.25 * r, skin)
	form(c, func(): c.begin(); c.ellipse(hx - 0.02 * r, hy - 0.12 * r, 0.25 * r, 0.17 * r, 0, PI * 0.95, TAU * 1.02); c.close(), Color("#141414"), hx, hy - 0.2 * r, 0.25 * r, {"spec": false})
	oval(c, hx - 0.08 * r, hy - 0.32 * r, 0.08 * r, 0.07 * r, Color("#141414"), 0.0, {"spec": false})
	if lv == 3: line(c, 0.03 * r, GOLD, func(): c.move(hx - 0.14 * r, hy - 0.32 * r); c.line_to(hx - 0.02 * r, hy - 0.32 * r))
	var vis := func():
		c.begin(); c.move(hx - 0.1 * r, hy - 0.08 * r); c.quad(hx + 0.18 * r, hy - 0.14 * r, hx + 0.33 * r, hy - 0.06 * r); c.line_to(hx + 0.3 * r, hy + 0.06 * r); c.quad(hx + 0.1 * r, hy + 0.04 * r, hx - 0.08 * r, hy + 0.04 * r); c.close()
	vis.call()
	c.lin_grad(hx - 0.1 * r, 0, hx + 0.33 * r, 0, Color("#ff3df2") if lv == 3 else Color("#3a7bff"), neon)
	c.fill(Color.WHITE)
	c.no_grad()
	c.stroke(INK, LW)
	c.save(); vis.call(); c.clip(); c.fill_rect(hx, hy - 0.1 * r, 0.05 * r, 0.2 * r, Color(1, 1, 1, 0.6)); c.fill_rect(hx + 0.08 * r, hy - 0.1 * r, 0.02 * r, 0.2 * r, Color(1, 1, 1, 0.6)); c.restore()
	if P.hurt > 0.35:
		line(c, 0.02 * r, INK, func(): c.move(hx + 0.1 * r, hy + 0.14 * r); c.line_to(hx + 0.22 * r, hy + 0.12 * r))
	else:
		line(c, 0.02 * r, INK, func(): c.move(hx + 0.12 * r, hy + 0.15 * r); c.quad(hx + 0.18 * r, hy + 0.12 * r, hx + 0.23 * r, hy + 0.12 * r))
	if lv == 1:
		form(c, func(): c.begin(); c.move(hx - 0.02 * r, hy + 0.08 * r); c.line_to(hx + 0.25 * r, hy + 0.1 * r); c.line_to(hx + 0.15 * r, hy + 0.25 * r); c.line_to(hx - 0.04 * r, hy + 0.2 * r); c.close(), Color("#2b2b33"), hx + 0.1 * r, hy + 0.16 * r, 0.15 * r, {"spec": false, "lw": LW * 0.8})
	c.restore()
	# katana arm: wind up overhead, slash forward
	var ka := ronin_ang(P)
	limb(c, r, -0.12 * r, -0.5 * r, 0.18 * r - sin(ka) * 0.46 * r, -0.45 * r + cos(ka) * 0.46 * r, 0.14 * r, sh(suit, -0.25), Color("#1a1a1a"), 0.2)
	c.save(); c.translate(0.18 * r, -0.45 * r); c.rotate(ka)
	sleeve(c, r, 0.34 * r, 0.15 * r, sh(suit, -0.1), Color("#1a1a1a"))
	c.translate(0, 0.34 * r)
	line(c, 0.07 * r, Color("#1a1a1a"), func(): c.move(0, -0.08 * r); c.line_to(0, 0.12 * r))
	line(c, 0.12 * r, GOLD, func(): c.move(-0.07 * r, 0.12 * r); c.line_to(0.07 * r, 0.12 * r))
	var bl := 1.15 * r if lv == 3 else (1.0 * r if lv == 2 else 0.9 * r)
	c.glow(0, 0.12 * r + bl * 0.5, bl * 0.45, rgba(200, 240, 255, 0.6) if lv == 1 else neon, 0.35 + 0.25 * sin(P.t * 8.0) + st * 0.4)
	c.begin(); c.move(-0.035 * r, 0.14 * r); c.line_to(-0.035 * r, 0.14 * r + bl); c.quad(0.04 * r, 0.14 * r + bl * 1.04, 0.05 * r, 0.14 * r + bl * 0.9); c.line_to(0.035 * r, 0.14 * r); c.close()
	c.fill(Color("#e9eef5") if lv == 1 else Color.WHITE); c.stroke(INK, LW * 0.8)
	if lv >= 2:
		c.begin(); c.move(0, 0.2 * r); c.line_to(0, 0.1 * r + bl * 0.92); c.stroke(neon, 0.025 * r)
	c.restore()
	c.restore()

# ---------------- Стрелок пустоши / Wasteland Gunner (slot owl) ----------------
static func d_owl(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var coat := Color("#3a2b24") if lv == 3 else (Color("#7a5232") if lv == 2 else Color("#8f6239"))
	var hat := Color("#1e1b1f") if lv == 3 else (Color("#5a3c24") if lv == 2 else Color("#6e4a2c"))
	var skin := Color("#d6a27a")
	var metal := Color("#c3cbd6")
	var aim: float = -P.act if P.act < 0 else 0.0
	var rec: float = sin(minf(1.0, P.act * 1.4) * PI) * 0.16 * r if P.act > 0 else 0.0
	legs(c, r, P, Color("#4b3d33"), Color("#3a2418"), 0.15)
	torso_push(c, r, P)
	# coat tails
	var fl: float = sin(P.t * 2.2) * 0.04 * r + (sin((P.w - 0.15) * TAU) * 0.09 * r if P.w != null else 0.0) + rec * 0.6
	var ct := func():
		c.begin(); c.move(-0.3 * r, -0.55 * r); c.line_to(0.3 * r, -0.55 * r); c.quad(0.38 * r, 0.1 * r, 0.36 * r + fl * 0.5, 0.7 * r); c.line_to(0.08 * r, 0.62 * r); c.line_to(-0.08 * r, 0.66 * r); c.line_to(-0.46 * r - fl, 0.74 * r); c.quad(-0.42 * r, 0.0, -0.3 * r, -0.55 * r); c.close()
	form(c, ct, coat, 0, 0, 0.7 * r)
	c.save(); ct.call(); c.clip()
	line(c, 0.02 * r, sh(coat, -0.35), func(): c.move(0.02 * r, -0.3 * r); c.line_to(0.0, 0.64 * r))
	if lv == 2:
		for i in 3: c.fill_rect(-0.5 * r, (-0.38 + i * 0.1) * r, 1.0 * r, 0.04 * r, Color("#b8432f"))
		c.fill_rect(-0.5 * r, -0.3 * r, 1.0 * r, 0.03 * r, Color("#e9c46a"))
	c.restore()
	if lv >= 2:
		line(c, 0.09 * r, Color("#4a3020"), func(): c.move(-0.28 * r, -0.5 * r); c.line_to(0.3 * r, 0.12 * r))
		for i in 5:
			var q := float(i) / 4.0
			var x := -0.22 * r + q * 0.48 * r
			var y := -0.44 * r + q * 0.52 * r
			c.begin(); c.round_rect(x - 0.02 * r, y - 0.05 * r, 0.04 * r, 0.09 * r, 0.015 * r); c.fill(Color("#e9c46a")); c.stroke(INK, LW * 0.5)
	# lapels / collar
	form(c, func(): c.begin(); c.move(-0.22 * r, -0.6 * r); c.line_to(0.26 * r, -0.6 * r); c.line_to(0.1 * r, -0.4 * r); c.line_to(-0.06 * r, -0.42 * r); c.close(), sh(coat, -0.15), 0, -0.5 * r, 0.25 * r, {"spec": false, "lw": LW * 0.8})
	# head
	c.save(); c.translate(0.08 * r, -0.84 * r + P.hy * r); c.rotate(P.hr + aim * 0.1)
	var hd := E(c, 0, 0, 0.24 * r, 0.26 * r)
	form(c, hd, skin, 0, 0, 0.26 * r)
	if lv == 3:
		c.save(); hd.call(); c.clip()
		c.begin(); c.move(0.02 * r, -0.3 * r); c.line_to(0.3 * r, -0.3 * r); c.line_to(0.3 * r, 0.3 * r); c.line_to(0.08 * r, 0.3 * r); c.line_to(0.0, 0.05 * r); c.close(); c.fill(metal)
		c.begin(); c.move(0.04 * r, -0.05 * r); c.line_to(0.25 * r, -0.06 * r); c.move(0.06 * r, 0.1 * r); c.line_to(0.24 * r, 0.12 * r); c.stroke(Color("#7d8796"), LW * 0.5)
		c.restore()
		hd.call(); c.stroke(INK, LW)
	# stubble jaw + scarf/respirator
	if lv == 1:
		var sc := func(): c.begin(); c.move(-0.2 * r, 0.02 * r); c.quad(0.1 * r, 0.08 * r, 0.27 * r, 0.02 * r); c.quad(0.26 * r, 0.22 * r, 0.04 * r, 0.3 * r); c.quad(-0.2 * r, 0.22 * r, -0.2 * r, 0.02 * r); c.close()
		form(c, sc, Color("#b23a2e"), 0.04 * r, 0.15 * r, 0.2 * r, {"spec": false})
		for ab in [[0.0, 0.12], [0.12, 0.18], [-0.1, 0.18], [0.08, 0.07]]:
			dot(c, ab[0] * r, ab[1] * r, 0.015 * r, rgba(255, 240, 220, 0.6))
	if lv == 2:
		form(c, func(): c.begin(); c.oval_path(0.12 * r, 0.12 * r, 0.15 * r, 0.12 * r), Color("#5b616b"), 0.12 * r, 0.12 * r, 0.15 * r, {"spec": false})
		oval(c, 0.24 * r, 0.16 * r, 0.06 * r, 0.06 * r, Color("#3a3e46"), 0.0, {"spec": false, "lw": LW * 0.8})
	if lv == 3:
		for k in 4:
			c.begin(); c.move(0.08 * r + k * 0.045 * r, 0.12 * r); c.line_to(0.08 * r + k * 0.045 * r, 0.2 * r); c.stroke(INK, LW * 0.6)
	# eyes: hat shadow, squint + cyborg eye
	c.save(); hd.call(); c.clip(); c.fill_rect(-0.3 * r, -0.3 * r, 0.6 * r, 0.22 * r, rgba(30, 15, 10, 0.35)); c.restore()
	var ey := -0.06 * r
	if P.hurt > 0.35:
		eyes(c, [[0.02 * r, ey]], 0.07 * r, P)
	else:
		line(c, 0.012 * r, INK, func(): c.move(-0.04 * r, ey); c.line_to(0.06 * r, ey + 0.01 * r))
	if lv > 1:
		dot(c, 0.17 * r, ey, 0.055 * r, INK)
		c.glow(0.17 * r, ey, 0.16 * r, rgba(255, 60, 40, 0.9), 0.6 + 0.3 * sin(P.t * 6.0) + aim * 0.4)
		dot(c, 0.17 * r, ey, 0.03 * r, Color("#ffd0c8"))
		if lv == 2:
			c.begin(); c.circle(0.17 * r, ey, 0.075 * r); c.stroke(Color("#9aa3ad"), LW * 0.6)
	else:
		line(c, 0.012 * r, INK, func(): c.move(0.12 * r, ey); c.line_to(0.22 * r, ey - 0.01 * r))
	if lv == 1: line(c, 0.03 * r, Color("#4a2e1e"), func(): c.move(0.08 * r, ey - 0.07 * r); c.line_to(0.24 * r, ey - 0.1 * r))
	# hat
	form(c, func(): c.begin(); c.oval_path(0.0, -0.2 * r, 0.52 * r, 0.11 * r, -0.06), hat, 0, -0.2 * r, 0.5 * r, {"spec": false})
	var cr := func():
		c.begin(); c.move(-0.24 * r, -0.2 * r); c.bez(-0.26 * r, -0.5 * r, -0.12 * r, -0.52 * r, 0, -0.44 * r); c.bez(0.12 * r, -0.52 * r, 0.26 * r, -0.5 * r, 0.24 * r, -0.22 * r); c.quad(0, -0.16 * r, -0.24 * r, -0.2 * r); c.close()
	form(c, cr, hat, 0, -0.35 * r, 0.3 * r)
	c.save(); cr.call(); c.clip(); c.fill_rect(-0.3 * r, -0.27 * r, 0.6 * r, 0.06 * r, Color("#9a1f1f") if lv == 3 else Color("#3a2416")); c.restore()
	c.restore()
	# rifle rig: pivots at the shoulder; low-ready between shots, raised to aim, kicks up on recoil
	var ra: float = 0.5 * (1.0 - aim) * (0.0 if P.act > 0 else 1.0) - (sin(minf(1.0, P.act * 1.4) * PI) * 0.38 if P.act > 0 else 0.0) + (sin(P.w * TAU) * 0.08 if P.w != null else sin(P.t * 1.3) * 0.03)
	var px := 0.0 - rec * 1.2
	var py := -0.46 * r + aim * 0.03 * r + rec * 0.2
	var ca := cos(ra)
	var sa := sin(ra)
	var L := 1.55 * r if lv == 3 else (1.4 * r if lv == 2 else 1.3 * r)
	var wood := Color("#2a2a30") if lv == 3 else Color("#8a5328")
	var glove := metal if lv == 3 else Color("#5a3a26")
	var gx := px + 0.16 * r * ca - 0.08 * r * sa
	var gy := py + 0.16 * r * sa + 0.08 * r * ca
	var fx2 := px + 0.62 * r * ca - 0.06 * r * sa
	var fy2 := py + 0.62 * r * sa + 0.06 * r * ca
	# far arm reaches the foregrip (drawn behind the rifle)
	line(c, 0.13 * r, sh(coat, -0.2), func(): c.move(-0.14 * r, -0.5 * r); c.quad((fx2 - 0.14 * r) / 2.0, fy2 + 0.12 * r, fx2, fy2))
	c.save(); c.translate(px, py); c.rotate(ra)
	form(c, func(): c.begin(); c.move(-0.28 * r, -0.04 * r); c.line_to(0.12 * r, -0.06 * r); c.line_to(0.14 * r, 0.08 * r); c.line_to(-0.28 * r, 0.16 * r); c.close(), wood, -0.08 * r, 0.05 * r, 0.25 * r, {"spec": false, "lw": LW * 0.85})
	form(c, func(): c.begin(); c.round_rect(0.1 * r, -0.08 * r, 0.34 * r, 0.15 * r, 0.04 * r), Color("#3b3f48"), 0.27 * r, 0, 0.2 * r, {"spec": false, "lw": LW * 0.85})
	line(c, 0.055 * r, Color("#2c3038"), func(): c.move(0.4 * r, -0.02 * r); c.line_to(L, -0.02 * r))
	form(c, func(): c.begin(); c.round_rect(0.42 * r, 0.0, 0.42 * r, 0.08 * r, 0.03 * r), wood, 0.6 * r, 0.04 * r, 0.2 * r, {"spec": false, "lw": LW * 0.8})
	var bolt: float = aim * 2.0 * 0.08 * r if (P.act < 0 and aim < 0.5) else 0.0
	form(c, func(): c.begin(); c.round_rect(0.2 * r - bolt, -0.12 * r, 0.05 * r, 0.06 * r, 0.02 * r), Color("#9aa3ad"), 0.22 * r, -0.09 * r, 0.04 * r, {"spec": false, "lw": LW * 0.6})
	if lv >= 2:
		var sl := 0.5 * r if lv == 3 else 0.38 * r
		form(c, func(): c.begin(); c.round_rect(0.14 * r, -0.2 * r, sl, 0.08 * r, 0.04 * r), Color("#22252c"), 0.3 * r, -0.16 * r, 0.2 * r, {"spec": false, "lw": LW * 0.8})
		dot(c, 0.14 * r + sl, -0.16 * r, 0.035 * r, Color("#ff6a5a") if lv == 3 else Color("#9ff6ff"))
	if lv == 3 and P.act <= 0 and aim > 0:
		c.begin(); c.move(L, -0.02 * r); c.line_to(L + 3.0 * r, -0.02 * r); c.stroke(Color(1.0, 0.23, 0.19, 0.25 + aim * 0.6), 1.2)
	c.restore()
	oval(c, fx2, fy2, 0.07 * r, 0.06 * r, glove, 0.0, {"spec": false, "lw": LW * 0.8})
	# near arm: shoulder to trigger grip, elbow tucked
	line(c, 0.14 * r, sh(coat, -0.06), func(): c.move(0.1 * r, -0.52 * r); c.quad(0.02 * r, gy - 0.1 * r, gx, gy))
	oval(c, gx, gy, 0.07 * r, 0.065 * r, glove, 0.0, {"spec": false, "lw": LW * 0.8})
	c.restore()

# ---------------- Панк с усилителем / Amp Punk (slot tort) ----------------
static func d_tort(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var jak := Color("#1b1b1f") if lv == 3 else Color("#2a2a30")
	var hair := Color("#ff2e8a") if lv == 3 else (Color("#38e05a") if lv == 2 else Color("#ff7a1a"))
	var skin := Color("#efc39b")
	var amp := Color("#2c2c34") if lv == 3 else Color("#3a3530")
	var t: float = P.t
	var sw: float = -P.act if P.act < 0 else 0.0
	var st: float = sin(minf(1.0, P.act * 1.5) * PI) if P.act > 0 else 0.0
	var bob: float = absf(sin(t * 4.0)) * 0.04 * r if (P.act == 0 and P.w == null) else 0.0
	c.translate(0, -bob)
	# amp stack on the back
	var ax := -0.62 * r
	var stack := 3 if lv == 3 else (2 if lv == 2 else 1)
	var ah := 0.48 * r
	for i in stack:
		var w := 0.62 * r + (0.08 * r if i == 0 else 0.0)
		var x := ax - w / 2.0 + 0.08 * r
		var yy := 0.62 * r - (i + 1) * ah + 0.1 * r - maxf(0.0, sin(t * 8.0 - i * 0.6)) * 0.025 * r * (i + 1)
		form(c, func(): c.begin(); c.round_rect(x, yy, w, ah - 0.03 * r, 0.06 * r), amp, x + w / 2.0, yy + ah / 2.0, 0.45 * r, {"spec": false})
		var pump: float = 1.0 + st * 0.2 + (maxf(0.0, sin(t * 8.0 + i)) * 0.05 if P.act == 0 else 0.0)
		c.begin(); c.circle(x + w / 2.0, yy + ah * 0.5, 0.15 * r * pump); c.fill(Color("#111111")); c.stroke(Color("#777777"), LW * 0.8)
		dot(c, x + w / 2.0, yy + ah * 0.5, 0.05 * r * pump, Color("#555555"))
		c.fill_rect(x + 0.06 * r, yy + 0.04 * r, 0.12 * r, 0.04 * r, GOLD if lv == 3 else Color("#d8c7a0"))
	if lv == 3:
		c.save(); c.translate(ax + 0.08 * r, 0.62 * r - 3.0 * ah)
		form(c, func(): c.begin(); c.move(0.04 * r, -0.2 * r); c.line_to(-0.08 * r, 0.02 * r); c.line_to(0.0, 0.02 * r); c.line_to(-0.04 * r, 0.18 * r); c.line_to(0.1 * r, -0.04 * r); c.line_to(0.02 * r, -0.04 * r); c.close(), Color("#ff2e8a"), 0, 0, 0.15 * r, {"spec": false, "lw": LW * 0.8})
		c.restore()
	line(c, 0.03 * r, Color("#111111"), func(): c.move(ax + 0.2 * r, 0.4 * r); c.quad(-0.1 * r, 0.95 * r, 0.25 * r, 0.2 * r))
	legs(c, r, P, Color("#2b2b33") if lv == 3 else Color("#3b4a7a"), Color("#111111"), 0.16)
	torso_push(c, r, P)
	# torso: leather jacket with studs
	var tor := func(): c.begin(); c.move(-0.32 * r, -0.6 * r); c.line_to(0.32 * r, -0.6 * r); c.line_to(0.36 * r, 0.32 * r); c.line_to(-0.36 * r, 0.32 * r); c.close()
	form(c, tor, jak, 0, -0.15 * r, 0.55 * r)
	c.save(); tor.call(); c.clip()
	c.begin(); c.move(-0.02 * r, -0.6 * r); c.line_to(0.2 * r, -0.6 * r); c.line_to(0.14 * r, 0.3 * r); c.line_to(0.0, 0.3 * r); c.close(); c.fill(Color("#f4f4f4") if lv == 1 else Color("#e0443e"))
	if lv == 1:
		c.save(); c.translate(0.1 * r, -0.15 * r); c.rotate(1.5); c.text("ROCK", -0.12 * r, 0.03 * r, 0.1 * r, Color("#2a2a30"), false); c.restore()
	for i in 5: dot(c, -0.26 * r, (-0.5 + i * 0.16) * r, 0.03 * r, Color("#cfd5dd"))
	c.restore()
	for s in [-1.0, 1.0]:
		for k in 3:
			c.begin(); c.move((s * 0.28 - 0.04 + k * 0.04) * r, -0.6 * r); c.line_to((s * 0.28 - 0.02 + k * 0.04) * r, -0.7 * r); c.line_to((s * 0.28 + k * 0.04) * r, -0.6 * r)
			c.fill(Color("#cfd5dd")); c.stroke(INK, LW * 0.5)
	head_push(c, r, P)
	# head + mohawk
	var hx := 0.07 * r
	var hy := -0.86 * r
	var spikes := 6 if lv == 3 else 5
	var hh := 0.55 if lv == 3 else 0.42
	for i in spikes:
		var a := -2.4 + i * (1.4 / (spikes - 1))
		var bx := hx + cos(a) * 0.18 * r
		var by := hy + sin(a) * 0.2 * r
		var tx := hx + cos(a) * (0.18 + hh) * r
		var ty := hy + sin(a) * (0.2 + hh) * r + sin(t * 6.0 + i) * 0.02 * r
		form(c, func(): c.begin(); c.move(bx - 0.06 * r, by + 0.03 * r); c.line_to(tx, ty); c.line_to(bx + 0.07 * r, by + 0.02 * r); c.close(), hair, (bx + tx) / 2.0, (by + ty) / 2.0, 0.2 * r, {"spec": false, "lw": LW * 0.8})
	var hd := head(c, r, hx, hy, 0.23 * r, 0.25 * r, skin)
	c.save(); hd.call(); c.clip(); c.fill_rect(hx - 0.3 * r, hy - 0.25 * r, 0.18 * r, 0.5 * r, Color("#2a2a30")); c.restore()
	# sunglasses
	form(c, func(): c.begin(); c.round_rect(hx, hy - 0.08 * r, 0.27 * r, 0.1 * r, 0.04 * r), Color("#111111"), hx + 0.13 * r, hy - 0.03 * r, 0.15 * r, {"spec": false, "lw": LW * 0.8})
	c.fill_rect(hx + 0.05 * r, hy - 0.06 * r, 0.04 * r, 0.03 * r, Color(1, 1, 1, 0.6))
	# mouth: yell when blasting
	if P.act != 0:
		c.begin(); c.oval_path(hx + 0.15 * r, hy + 0.12 * r, 0.06 * r, 0.04 * r + st * 0.04 * r); c.fill(Color("#5a1a1a")); c.stroke(INK, LW * 0.8)
	else:
		line(c, 0.02 * r, INK, func(): c.move(hx + 0.1 * r, hy + 0.12 * r); c.line_to(hx + 0.22 * r, hy + 0.1 * r))
	if lv >= 2:
		c.begin(); c.circle(hx - 0.02 * r, hy + 0.04 * r, 0.03 * r); c.stroke(GOLD, LW * 0.6)
	c.restore()
	# guitar: moves on its own, hands follow it
	var gA: float = -0.55 - sw * 0.35 + st * 0.25 + (sin(t * 4.0) * 0.05 if P.act == 0 else 0.0)
	var gx0 := 0.1 * r
	var gy0: float = 0.02 * r + (absf(sin(t * 4.0)) * 0.03 * r if P.act == 0 else 0.0)
	var ga_c := cos(gA)
	var ga_s := sin(gA)
	var nkx := 0.58 * r + sin(t * 2.0) * 0.06 * r
	var nk := Vector2(gx0 + nkx * ga_c, gy0 + nkx * ga_s)
	var strum: float = sin(t * 10.0) * 0.07 * r if P.act == 0 else -sw * 0.12 * r
	var smx := -0.06 * r
	var smy := strum - 0.04 * r
	var sm := Vector2(gx0 + smx * ga_c - smy * ga_s, gy0 + smx * ga_s + smy * ga_c)
	limb(c, r, -0.12 * r, -0.47 * r, nk.x, nk.y, 0.15 * r, sh(jak, -0.1), skin, 0.22)
	c.save(); c.translate(gx0, gy0); c.rotate(gA)
	var gb := Color("#e7e7ea") if lv == 3 else (Color("#38e05a") if lv == 2 else Color("#d9342b"))
	var body := func():
		c.begin(); c.move(-0.3 * r, -0.02 * r); c.bez(-0.36 * r, -0.24 * r, -0.1 * r, -0.3 * r, 0.02 * r, -0.16 * r); c.line_to(0.12 * r, -0.12 * r); c.line_to(0.12 * r, 0.12 * r); c.line_to(0.02 * r, 0.16 * r); c.bez(-0.1 * r, 0.3 * r, -0.36 * r, 0.24 * r, -0.3 * r, 0.02 * r); c.close()
	form(c, body, gb, -0.12 * r, 0, 0.3 * r)
	line(c, 0.06 * r, Color("#6b3f1f"), func(): c.move(0.1 * r, 0); c.line_to(0.78 * r, 0))
	form(c, func(): c.begin(); c.move(0.76 * r, -0.06 * r); c.line_to(0.96 * r, -0.12 * r); c.line_to(0.96 * r, 0.06 * r); c.line_to(0.76 * r, 0.05 * r); c.close(), Color("#1d1d22"), 0.86 * r, 0, 0.1 * r, {"spec": false, "lw": LW * 0.7})
	c.fill_rect(-0.16 * r, -0.08 * r, 0.06 * r, 0.16 * r, Color("#111111"))
	c.fill_rect(-0.04 * r, -0.07 * r, 0.04 * r, 0.14 * r, Color("#111111"))
	c.restore()
	limb(c, r, 0.18 * r, -0.44 * r, sm.x, sm.y, 0.15 * r, jak, skin, -0.15)
	c.restore()

# ---------------- Кристальная гуру / Crystal Guru (slot witch) ----------------
static func d_witch(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var robe := Color("#f7f2ff") if lv == 3 else (Color("#7fd1c3") if lv == 2 else Color("#e7a6d6"))
	var robe2 := sh(robe, -0.15)
	var cry := Color("#b48cff") if lv == 3 else (Color("#5ff0e0") if lv == 2 else Color("#ff9ad9"))
	var skin := Color("#c9906a")
	var hairC := Color("#f5f5f5") if lv == 3 else Color("#3a2a5a")
	var t: float = P.t
	var flt := sin(t * 2.0) * 0.05 * r + (-0.12 * r if lv == 3 else 0.0)
	var cast: float = -P.act if P.act < 0 else (1.0 - P.act if P.act > 0 else 0.0)
	# aura
	c.glow(0, -0.2 * r, 1.15 * r, rgba(200, 170, 255, 0.9) if lv == 3 else rgba(255, 200, 240, 0.8), 0.25 + 0.15 * sin(t * 2.0) + cast * 0.3)
	c.translate(0, flt)
	if lv == 3:
		c.save(); c.alpha = 0.75
		for i in 10:
			var a := float(i) / 10.0 * TAU + t * 0.4
			star(c, cos(a) * 0.75 * r, -0.85 * r + sin(a) * 0.75 * r, 0.05 * r, 4, Color("#fff3c4"), true)
		c.restore()
	# hair long behind
	form(c, func(): c.begin(); c.move(-0.2 * r, -1.0 * r); c.quad(-0.5 * r, -0.6 * r, -0.36 * r, -0.1 * r); c.line_to(0.0, -0.2 * r); c.quad(0.1 * r, -0.6 * r, 0.1 * r, -0.9 * r); c.close(), hairC, -0.15 * r, -0.6 * r, 0.4 * r, {"spec": false})
	torso_push(c, r, P)
	# robe
	var rb := func():
		c.begin(); c.move(-0.22 * r, -0.62 * r); c.line_to(0.26 * r, -0.62 * r); c.quad(0.5 * r, 0.2 * r, 0.55 * r, 0.9 * r); c.quad(0, 1.0 * r, -0.55 * r, 0.9 * r); c.quad(-0.48 * r, 0.2 * r, -0.22 * r, -0.62 * r); c.close()
	form(c, rb, robe, 0, 0.1 * r, 0.8 * r)
	c.save(); rb.call(); c.clip()
	for i in 3:
		c.begin(); c.move((-0.1 + i * 0.15) * r, -0.2 * r); c.quad((-0.15 + i * 0.18) * r, 0.4 * r, (-0.25 + i * 0.25) * r, 0.95 * r); c.stroke(robe2, LW * 0.7)
	for i in range(-3, 4):
		c.begin(); c.move(i * 0.16 * r, 0.82 * r); c.line_to(i * 0.16 * r + 0.06 * r, 0.9 * r); c.line_to(i * 0.16 * r, 0.98 * r); c.line_to(i * 0.16 * r - 0.06 * r, 0.9 * r); c.close(); c.fill(GOLD if lv == 3 else Color("#7a4bc4"))
	c.restore()
	# bead necklace
	for i in 9:
		var a := 0.3 + float(i) / 8.0 * 2.5
		c.begin(); c.circle(0.02 * r + cos(a) * 0.24 * r, -0.62 * r + sin(a) * 0.2 * r, 0.035 * r)
		c.fill(cry if i == 4 else (Color("#d98b3a") if i % 2 == 0 else Color("#a35b2a"))); c.stroke(INK, LW * 0.4)
	head_push(c, r, P)
	var hx := 0.04 * r
	var hy := -0.85 * r
	head(c, r, hx, hy, 0.22 * r, 0.24 * r, skin)
	form(c, func(): c.begin(); c.ellipse(hx - 0.02 * r, hy - 0.1 * r, 0.25 * r, 0.18 * r, 0, PI * 0.9, TAU * 1.03); c.close(), hairC, hx, hy - 0.18 * r, 0.25 * r, {"spec": false})
	# headband + third-eye gem
	line(c, 0.06 * r, GOLD if lv == 3 else Color("#7a4bc4"), func(): c.move(hx - 0.22 * r, hy - 0.1 * r); c.quad(hx, hy - 0.16 * r, hx + 0.22 * r, hy - 0.1 * r))
	c.glow(hx + 0.12 * r, hy - 0.13 * r, 0.15 * r, cry, 0.4 + cast * 0.6)
	star(c, hx + 0.12 * r, hy - 0.13 * r, 0.05 * r, 4, cry)
	# closed serene eyes (open when casting)
	if cast > 0.5 and P.hurt <= 0.35:
		eyes(c, [[hx + 0.13 * r, hy]], 0.06 * r, P, {"iris": cry})
	else:
		c.begin(); c.arc(hx + 0.13 * r, hy - 0.01 * r, 0.05 * r, 0.2, PI - 0.2); c.stroke(INK, LW * 0.8)
	c.begin(); c.arc(hx + 0.15 * r, hy + 0.12 * r, 0.04 * r, 0.2, 2.6); c.stroke(INK, LW * 0.8)
	c.restore()
	# arms raised holding a crystal
	var lift := cast * 0.25 * r
	var cx: float = 0.62 * r + P.arm * 0.05 * r
	var cy := -0.42 * r - lift + sin(t * 2.1) * 0.035 * r
	limb(c, r, 0.16 * r, -0.5 * r, cx - 0.06 * r, cy + 0.22 * r, 0.16 * r, robe2, skin, -0.15)
	var cs := (0.24 if lv == 3 else (0.2 if lv == 2 else 0.16)) * r
	c.glow(cx, cy, cs * 2.6, cry, 0.5 + 0.3 * sin(t * 3.0) + cast * 0.5)
	c.save(); c.translate(cx, cy); c.rotate(t * (1.0 if lv == 3 else 0.5))
	form(c, func(): c.begin(); c.move(0, -cs * 1.4); c.line_to(cs * 0.7, -cs * 0.2); c.line_to(cs * 0.4, cs); c.line_to(-cs * 0.4, cs); c.line_to(-cs * 0.7, -cs * 0.2); c.close(), cry, 0, 0, cs, {"lw": LW * 0.85})
	c.begin(); c.move(0, -cs * 1.4); c.line_to(0, cs); c.move(-cs * 0.7, -cs * 0.2); c.line_to(cs * 0.7, -cs * 0.2); c.stroke(Color(1, 1, 1, 0.75), LW * 0.5)
	c.restore()
	if lv >= 2:
		var n := 3 if lv == 3 else 2
		for i in n:
			var a := t * 1.6 + i * TAU / n
			if sin(a) < 0: continue
			star(c, cos(a) * 0.75 * r, -0.2 * r + sin(a) * 0.25 * r, 0.06 * r, 4, cry)
	# incense stick in the other hand (lv1/2)
	if lv < 3:
		line(c, 0.02 * r, Color("#6b3f1f"), func(): c.move(-0.36 * r, -0.1 * r); c.line_to(-0.42 * r, -0.5 * r))
		for i in 3:
			dot(c, -0.42 * r + sin(t * 2.0 + i) * 0.06 * r, -0.58 * r - i * 0.12 * r - fmod(t * 0.2, 1.0) * 0.1 * r, (0.04 + i * 0.02) * r, Color(1, 1, 1, 0.45))
	c.restore()

# ---------------- Зомби-хулиганы / Zombie Bullies (slot bees) ----------------
static func d_bees(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var skin := Color("#9fd18a") if lv == 3 else Color("#a8c98a")
	var jac := Color("#7a1fa0") if lv == 3 else (Color("#1f4fb3") if lv == 2 else Color("#2f7a3a"))
	var sleeveC := Color("#f2efe6")
	var t: float = P.t
	var sw: float = -P.act if P.act < 0 else 0.0
	var st: float = P.act if P.act > 0 else 0.0
	var shamble: float = sin(P.w * TAU) * 0.08 if P.w != null else sin(t * 1.7) * 0.05
	c.rotate(shamble + 0.08)
	legs(c, r, P, Color("#3b4a7a"), Color("#e9e4d8"), 0.16)
	torso_push(c, r, P)
	# letterman jacket
	var tor := func(): c.begin(); c.move(-0.32 * r, -0.58 * r); c.line_to(0.32 * r, -0.58 * r); c.line_to(0.38 * r, 0.3 * r); c.line_to(-0.36 * r, 0.32 * r); c.close()
	form(c, tor, jac, 0, -0.15 * r, 0.55 * r)
	c.save(); tor.call(); c.clip()
	c.fill_rect(-0.5 * r, 0.22 * r, 1.0 * r, 0.05 * r, Color("#f2efe6"))
	c.fill_rect(-0.5 * r, -0.62 * r, 1.0 * r, 0.07 * r, Color("#f2efe6"))
	if lv == 3: star(c, 0.14 * r, -0.22 * r, 0.13 * r, 5, GOLD, true)
	else: c.text("Z", 0.14 * r, -0.12 * r, 0.32 * r, Color("#f2efe6"))
	c.begin(); c.move(-0.2 * r, 0.1 * r); c.line_to(-0.05 * r, 0.28 * r); c.line_to(-0.25 * r, 0.3 * r); c.fill(rgba(60, 20, 20, 0.5))
	c.restore()
	# far arm reaching
	var ba: float = (-2.4 * sw if P.act < 0 else (-2.4 + eo(minf(1.0, st * 1.7)) * 2.2 if P.act > 0 else -0.9)) - P.arm * 0.7
	if lv >= 2 and P.act != 0:
		limb(c, r, -0.2 * r, -0.44 * r, 0.22 * r - sin(ba) * 0.52 * r, -0.42 * r + cos(ba) * 0.52 * r, 0.16 * r, sh(sleeveC, -0.15), skin, 0.2)
	else:
		c.save(); c.translate(-0.2 * r, -0.42 * r); c.rotate(-1.4 + sin(t * 2.0) * 0.1 - sw * 0.3 + st * 0.2 + P.arm)
		sleeve(c, r, 0.48 * r, 0.16 * r, sh(sleeveC, -0.15), skin)
		c.restore()
	# head
	var hx := 0.08 * r
	var hy := -0.86 * r
	var tilt := sin(t * 1.3) * 0.12 - 0.1
	c.save(); c.translate(hx, hy + P.hy * r); c.rotate(tilt + P.hr)
	head(c, r, 0, 0, 0.25 * r, 0.26 * r, skin)
	if lv == 1:
		form(c, func(): c.begin(); c.move(-0.24 * r, -0.05 * r); c.bez(-0.3 * r, -0.35 * r, 0.1 * r, -0.45 * r, 0.32 * r, -0.24 * r); c.quad(0.1 * r, -0.2 * r, -0.24 * r, -0.05 * r); c.close(), Color("#2a1d14"), 0, -0.25 * r, 0.3 * r, {"spec": false})
	if lv == 2:
		form(c, func(): c.begin(); c.ellipse(0, -0.12 * r, 0.27 * r, 0.17 * r, 0, PI, TAU); c.close(), Color("#e0443e"), 0, -0.2 * r, 0.27 * r, {"spec": false})
		form(c, func(): c.begin(); c.oval_path(-0.3 * r, -0.12 * r, 0.14 * r, 0.05 * r), Color("#b5302b"), -0.3 * r, -0.12 * r, 0.14 * r, {"spec": false, "lw": LW * 0.8})
	if lv == 3:
		for i in 5:
			var a := -2.6 + i * 0.45
			form(c, func(): c.begin(); c.move(cos(a - 0.2) * 0.22 * r, sin(a - 0.2) * 0.22 * r); c.line_to(cos(a) * 0.42 * r, sin(a) * 0.42 * r); c.line_to(cos(a + 0.2) * 0.22 * r, sin(a + 0.2) * 0.22 * r); c.close(), GOLD, cos(a) * 0.3 * r, sin(a) * 0.3 * r, 0.1 * r, {"spec": false, "lw": LW * 0.7})
	# stitches, one droopy eye + one big eye
	line(c, 0.015 * r, Color("#5a3a3a"), func(): c.move(-0.12 * r, -0.15 * r); c.line_to(-0.02 * r, 0.08 * r))
	for k in 3:
		var y := -0.1 * r + k * 0.07 * r
		line(c, 0.012 * r, Color("#5a3a3a"), func(): c.move(-0.12 * r + k * 0.03 * r, y); c.line_to(-0.04 * r + k * 0.03 * r, y - 0.02 * r))
	if P.hurt > 0.35:
		eyes(c, [[0.1 * r, -0.02 * r]], 0.07 * r, P)
	else:
		c.begin(); c.circle(0.18 * r, -0.03 * r, 0.07 * r); c.fill(Color("#fffbe0")); c.stroke(INK, LW * 0.8)
		dot(c, 0.2 * r, -0.02 * r, 0.025 * r, INK)
		c.begin(); c.circle(0.04 * r, -0.02 * r, 0.045 * r); c.fill(Color("#fffbe0")); c.stroke(INK, LW * 0.8)
		c.fill_rect(0.0, -0.08 * r, 0.1 * r, 0.05 * r, skin)
	# grin with tooth gap
	c.begin(); c.move(0.06 * r, 0.12 * r); c.quad(0.16 * r, 0.18 * r + st * 0.05 * r, 0.24 * r, 0.1 * r); c.stroke(INK, LW * 0.8)
	c.fill_rect(0.12 * r, 0.12 * r, 0.04 * r, 0.04 * r, Color("#fffbe0"))
	c.restore()
	# near arm with bat (lv2+) or fist
	c.save(); c.translate(0.22 * r, -0.42 * r); c.rotate(ba)
	sleeve(c, r, 0.4 * r, 0.16 * r, sleeveC, skin)
	if lv >= 2:
		line(c, 0.09 * r, Color("#c9c9cf") if lv == 3 else Color("#b07a44"), func(): c.move(0, 0.4 * r); c.line_to(0, 1.0 * r))
		if lv == 3:
			for k in [0.6, 0.75, 0.9]: c.fill_rect(-0.07 * r, k * r, 0.14 * r, 0.02 * r, Color("#777777"))
	c.restore()
	c.restore()

# ---------------- Робот-автомат / Vending Bot (slot cactus) ----------------
static func d_cactus(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var shell := Color("#2b2f3a") if lv == 3 else (Color("#d13a2e") if lv == 2 else Color("#2f7fd1"))
	var trim := GOLD if lv == 3 else Color("#f2efe6")
	var t: float = P.t
	var sw: float = -P.act if P.act < 0 else 0.0
	var st: float = sin(minf(1.0, P.act * 1.6) * PI) if P.act > 0 else 0.0
	var hum := sin(t * 20.0) * 0.006 * r
	c.translate(hum, 0)
	# stubby legs
	for s in [-1.0, 1.0]:
		form(c, func(): c.begin(); c.round_rect(s * 0.36 * r - 0.1 * r, 0.78 * r, 0.2 * r, 0.2 * r, 0.04 * r), Color("#3a3d46"), s * 0.36 * r, 0.88 * r, 0.12 * r, {"spec": false})
	torso_push(c, r, P)
	# arm (far) mechanical claw
	c.save(); c.translate(-0.55 * r, -0.1 * r); c.rotate(0.3 + sin(t * 1.5) * 0.05)
	line(c, 0.1 * r, Color("#8b929e"), func(): c.move(0, 0); c.line_to(-0.1 * r, 0.45 * r))
	oval(c, -0.1 * r, 0.5 * r, 0.1 * r, 0.1 * r, Color("#5a606b"), 0.0, {"spec": false})
	c.restore()
	# cabinet
	var W := 1.1 * r if lv == 3 else r
	var Ht := 1.9 * r if lv == 3 else 1.75 * r
	var x0 := -W / 2.0
	var y0 := 0.84 * r - Ht
	var cab := func(): c.begin(); c.round_rect(x0, y0, W, Ht, 0.12 * r)
	form(c, cab, shell, 0, y0 + Ht / 2.0, 0.9 * r)
	c.save(); cab.call(); c.clip()
	# glass window with cans
	var gx := x0 + 0.1 * r
	var gy := y0 + 0.42 * r
	var gw := W * 0.56
	var gh := Ht * 0.52
	c.fill_rect(gx, gy, gw, gh, Color("#1d2a3a"))
	var cols := [Color("#e0443e"), Color("#ffd23a"), Color("#38e05a"), Color("#5fd0ff")]
	for row in 3:
		for k in 3:
			c.fill_rect(gx + 0.04 * r + k * gw / 3.0, gy + 0.06 * r + row * gh / 3.0, gw / 3.0 - 0.08 * r, gh / 3.0 - 0.12 * r, cols[(row + k) % 4])
			c.fill_rect(gx + 0.05 * r + k * gw / 3.0, gy + 0.07 * r + row * gh / 3.0, 0.03 * r, gh / 3.0 - 0.14 * r, Color(1, 1, 1, 0.35))
	c.begin(); c.move(gx + gw * 0.3, gy); c.line_to(gx + gw * 0.55, gy); c.line_to(gx + gw * 0.2, gy + gh); c.line_to(gx, gy + gh); c.fill(Color(1, 1, 1, 0.22))
	c.stroke_rect(gx, gy, gw, gh, INK, LW * 0.8)
	# buttons column + slot
	for i in 4:
		var bx := gx + gw + 0.12 * r
		var by := gy + 0.08 * r + i * 0.14 * r
		c.begin(); c.round_rect(bx, by, 0.14 * r, 0.09 * r, 0.03 * r); c.fill(Color("#fff59a") if i == (int(t * 3.0) % 4) else trim); c.stroke(INK, LW * 0.5)
	c.fill_rect(gx + gw + 0.15 * r, gy + 0.7 * r, 0.08 * r, 0.14 * r, Color("#111111"))
	# dispense mouth (the bite)
	var mo := 0.06 * r + st * 0.12 * r + sw * 0.03 * r
	var my := y0 + Ht - 0.32 * r - mo * 0.5
	c.begin(); c.round_rect(gx, my, gw, mo + 0.06 * r, 0.04 * r); c.fill(Color("#111111"))
	for k in 5:
		var tx := gx + 0.04 * r + k * gw / 5.0
		c.begin(); c.move(tx, my); c.line_to(tx + gw / 10.0, my + 0.06 * r); c.line_to(tx + gw / 5.0 - 0.02 * r, my); c.fill(Color("#e9eef5"))
	c.restore()
	head_push(c, r, P)
	# top sign with robot eyes
	var sy := y0 - 0.02 * r
	form(c, func(): c.begin(); c.round_rect(x0 - 0.04 * r, sy, W + 0.08 * r, 0.38 * r, 0.1 * r), Color("#14161c") if lv == 3 else Color("#1b1d24"), 0, sy + 0.19 * r, 0.5 * r, {"spec": false})
	var angry: bool = P.act != 0 or P.hurt > 0.35
	var ec := Color("#ff3b30") if lv == 3 else Color("#7dffef")
	for ex in [-0.18 * r, 0.18 * r]:
		c.glow(ex + 0.04 * r, sy + 0.19 * r, 0.18 * r, ec, 0.6)
		c.begin()
		if angry:
			c.move(ex - 0.1 * r, sy + 0.1 * r); c.line_to(ex + 0.14 * r, sy + 0.17 * r); c.line_to(ex + 0.12 * r, sy + 0.28 * r); c.line_to(ex - 0.1 * r, sy + 0.24 * r)
		else:
			c.round_rect(ex - 0.08 * r, sy + 0.12 * r, 0.2 * r, 0.14 * r, 0.05 * r)
		c.fill(ec)
	# antenna (lv2+), crown lights (lv3)
	if lv >= 2:
		line(c, 0.03 * r, Color("#8b929e"), func(): c.move(0.2 * r, sy); c.line_to(0.3 * r, sy - 0.3 * r))
		c.begin(); c.circle(0.3 * r, sy - 0.33 * r, 0.06 * r); c.fill(Color("#ff3b30") if int(t * 2.0) % 2 == 1 else Color("#ffd23a")); c.stroke(INK, LW * 0.7)
	if lv == 3:
		for i in range(-2, 3):
			dot(c, i * 0.2 * r, sy - 0.06 * r, 0.035 * r, GOLD if posmod(int(t * 5.0) + i, 2) == 1 else Color.WHITE)
	c.restore()
	# near arm: punching can-claw
	var punch := st * 0.45 * r - sw * 0.1 * r
	c.save(); c.translate(0.5 * r, -0.05 * r)
	line(c, 0.1 * r, Color("#8b929e"), func(): c.move(0, 0); c.line_to(0.25 * r + punch, 0.12 * r))
	form(c, func(): c.begin(); c.round_rect(0.2 * r + punch, 0.0, 0.24 * r, 0.24 * r, 0.06 * r), GOLD if lv == 3 else Color("#5a606b"), 0.32 * r + punch, 0.12 * r, 0.15 * r, {"spec": false})
	c.restore()
	# side stripe
	c.save(); cab.call(); c.clip(); c.fill_rect(x0, y0 + 0.3 * r, W, 0.06 * r, trim); c.restore()
	c.restore()

# ---------------- Безумный учёный / Mad Scientist (slot moth) ----------------
static func d_moth(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var coat := Color("#eef2f5")
	var skin := Color("#f0d2b6")
	var hair := Color("#b6f5ff") if lv == 3 else Color("#c9d3dc")
	var goo := Color("#b6ff3a") if lv == 3 else Color("#7dff6a")
	var t: float = P.t
	var aim: float = -P.act if P.act < 0 else 0.0
	var rec: float = sin(minf(1.0, P.act * 1.5) * PI) * 0.1 * r if P.act > 0 else 0.0
	legs(c, r, P, Color("#6b5a45"), Color("#3a2a1e"), 0.14)
	torso_push(c, r, P)
	# lab coat
	var ct := func():
		c.begin(); c.move(-0.3 * r, -0.6 * r); c.line_to(0.3 * r, -0.6 * r); c.quad(0.4 * r, 0.1 * r, 0.4 * r, 0.66 * r); c.line_to(-0.42 * r, 0.7 * r); c.quad(-0.42 * r, 0.0, -0.3 * r, -0.6 * r); c.close()
	form(c, ct, coat, 0, 0, 0.7 * r)
	c.save(); ct.call(); c.clip()
	c.fill_rect(0.0, -0.6 * r, 0.08 * r, 0.7 * r, Color("#7b8d9c"))
	c.begin(); c.move(-0.02 * r, -0.6 * r); c.line_to(0.18 * r, -0.6 * r); c.line_to(0.04 * r, -0.2 * r); c.fill(Color("#5a3fb4") if lv == 2 else Color("#9fb3c4"))
	for abs_ in [[-0.2, 0.3, 0.06], [0.2, 0.5, 0.05], [-0.05, 0.55, 0.04]]:
		dot(c, abs_[0] * r, abs_[1] * r, abs_[2] * r, Color(goo.r, goo.g, goo.b, 0.75))
	c.fill_rect(-0.22 * r, -0.4 * r, 0.1 * r, 0.03 * r, Color("#dd3344"))
	c.restore()
	# back tank (lv2+)
	if lv >= 2:
		form(c, func(): c.begin(); c.round_rect(-0.6 * r, -0.55 * r, 0.24 * r, 0.7 * r, 0.1 * r), Color("#8b929e"), -0.48 * r, -0.2 * r, 0.35 * r, {"spec": false})
		c.save(); c.begin(); c.round_rect(-0.56 * r, -0.45 * r, 0.16 * r, 0.5 * r, 0.06 * r); c.clip(); c.fill_rect(-0.6 * r, -0.2 * r + sin(t * 3.0) * 0.04 * r, 0.3 * r, 0.5 * r, goo); c.restore()
		c.begin(); c.round_rect(-0.56 * r, -0.45 * r, 0.16 * r, 0.5 * r, 0.06 * r); c.stroke(INK, LW * 0.7)
		line(c, 0.04 * r, Color("#3a3d46"), func(): c.move(-0.48 * r, 0.15 * r); c.quad(-0.1 * r, 0.4 * r, 0.3 * r, -0.28 * r))
	# flask held up in far hand
	var shk := 16.0 if P.w != null else 3.5
	var fkx := -0.36 * r + sin(t * shk) * 0.05 * r
	var fky := -0.92 * r + absf(cos(t * shk)) * 0.05 * r
	limb(c, r, -0.2 * r, -0.46 * r, fkx, fky + 0.12 * r, 0.15 * r, sh(coat, -0.1), skin, 0.2)
	form(c, func(): c.begin(); c.move(fkx - 0.04 * r, fky - 0.12 * r); c.line_to(fkx + 0.04 * r, fky - 0.12 * r); c.line_to(fkx + 0.12 * r, fky + 0.08 * r); c.quad(fkx, fky + 0.14 * r, fkx - 0.12 * r, fky + 0.08 * r); c.close(), goo, fkx, fky, 0.12 * r, {"lw": LW * 0.8})
	for i in 3:
		var b := fmod(t * 0.8 + i / 3.0, 1.0)
		dot(c, fkx + sin(i * 2.0 + t) * 0.04 * r, fky - 0.15 * r - b * 0.3 * r, 0.03 * r, Color(goo.r, goo.g, goo.b, 1.0 - b))
	head_push(c, r, P)
	# head: wild hair, unibrow, drool
	var hx := 0.07 * r
	var hy := -0.88 * r
	var spikes := 9 if lv == 3 else 7
	form(c, func():
		c.begin()
		for i in spikes + 1:
			var a := PI * 0.75 + float(i) / spikes * PI * 1.25
			var rr := (0.3 if i % 2 == 1 else 0.42) * r + (0.06 * r if lv == 3 else 0.0)
			if i == 0: c.move(hx - 0.04 * r + cos(a) * rr, hy - 0.04 * r + sin(a) * rr * 0.95)
			else: c.line_to(hx - 0.04 * r + cos(a) * rr, hy - 0.04 * r + sin(a) * rr * 0.95)
		c.close(), hair, hx - 0.04 * r, hy - 0.15 * r, 0.4 * r, {"spec": false})
	head(c, r, hx, hy, 0.24 * r, 0.26 * r, skin)
	brow(c, hx + 0.12 * r, hy - 0.1 * r, 0.3 * r, 1.0 if P.act != 0 else -0.3)
	if lv == 1:
		if P.hurt > 0.35:
			eyes(c, [[hx + 0.14 * r, hy - 0.01 * r]], 0.05 * r, P)
		else:
			c.begin(); c.circle(hx + 0.16 * r, hy - 0.01 * r, 0.04 * r); c.fill(Color.WHITE); c.stroke(INK, LW * 0.7)
			dot(c, hx + 0.17 * r, hy, 0.015 * r, INK)
	else:
		var gc := Color("#ff3df2") if lv == 3 else Color("#ffd23a")
		c.begin(); c.oval_path(hx + 0.15 * r, hy - 0.01 * r, 0.07 * r, 0.06 * r); c.fill(Color("#3a3d46"))
		c.begin(); c.oval_path(hx + 0.15 * r, hy - 0.01 * r, 0.045 * r, 0.04 * r); c.fill(gc)
		c.glow(hx + 0.15 * r, hy, 0.12 * r, gc, 0.4 + aim * 0.5)
	# mouth line + drool
	line(c, 0.018 * r, INK, func(): c.move(hx + 0.06 * r, hy + 0.14 * r); c.quad(hx + 0.14 * r, hy + 0.1 * r, hx + 0.24 * r, hy + 0.14 * r))
	c.begin(); c.oval_path(hx + 0.2 * r, hy + 0.19 * r + sin(t * 2.0) * 0.01 * r, 0.015 * r, 0.03 * r); c.fill(Color("#bff1ff"))
	c.restore()
	# ray gun
	var gx0: float = 0.42 * r - rec * 1.3
	var gy0: float = -0.28 * r + P.arm * 0.05 * r - aim * 0.04 * r
	c.save(); c.translate(gx0, gy0); c.rotate(-rec / r * 2.2 - aim * 0.08)
	var gl := 0.58 * r if lv == 3 else 0.46 * r
	form(c, func(): c.begin(); c.round_rect(-0.08 * r, -0.08 * r, gl, 0.16 * r, 0.07 * r), Color("#f2c14e") if lv == 3 else Color("#c9d3dc"), gl * 0.4, 0, 0.3 * r, {"spec": false})
	for k in range(1, 3): c.fill_rect(-0.08 * r + k * gl * 0.25, -0.08 * r, 0.04 * r, 0.16 * r, Color("#3a3d46"))
	form(c, func(): c.begin(); c.move(-0.02 * r, 0.06 * r); c.line_to(0.08 * r, 0.06 * r); c.line_to(0.04 * r, 0.24 * r); c.line_to(-0.06 * r, 0.22 * r); c.close(), Color("#5a606b"), 0.02 * r, 0.15 * r, 0.1 * r, {"spec": false, "lw": LW * 0.7})
	oval(c, gl - 0.06 * r, 0, 0.07 * r, 0.1 * r, Color("#3a3d46"), 0.0, {"spec": false, "lw": LW * 0.8})
	c.glow(gl - 0.02 * r, 0, 0.2 * r, goo, 0.5 + aim * 0.5 + sin(t * 9.0) * 0.15)
	dot(c, gl - 0.04 * r, 0, 0.04 * r, goo)
	c.restore()
	limb(c, r, 0.12 * r, -0.44 * r, gx0 + 0.02 * r, gy0 + 0.1 * r, 0.15 * r, coat, skin, -0.12)
	c.restore()

# ---------------- Курьер-паркурщик / Parkour Courier ----------------
static func courier_ang(P: Dictionary) -> float:
	var G: float = -0.3 + P.arm * 0.7 + sin(P.t * PI) * 0.04
	var p = P.ap
	if p == null:
		return G
	if p < 0.42: return lerpf(G, 2.55, eio(p / 0.42))
	if p < 0.54: return lerpf(2.55, -1.2, eo((p - 0.42) / 0.12))
	if p < 0.72: return -1.2 + sin((p - 0.54) / 0.18 * PI) * 0.1
	return lerpf(-1.2, G, eio((p - 0.72) / 0.28))

static func d_courier(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var jac := Color("#1d1d28") if lv == 3 else (Color("#2fbf5a") if lv == 2 else Color("#ffcf2e"))
	var neon := Color("#ff3df2")
	var trim := neon if lv == 3 else (Color("#f2efe6") if lv == 2 else Color("#2a2a30"))
	var skin := Color("#e9b48a")
	var t: float = P.t
	var st: float = P.act if P.act > 0 else 0.0
	var idle: bool = P.anim == "idle"
	var u := idle_u(P)
	# long running strides with high back kicks
	legs(c, r, P, Color("#2a2d3a") if lv == 3 else Color("#3a4152"), neon if lv == 3 else Color("#f4f4f4"), 0.15, 0.15, 0.24)
	torso_push(c, r, P)
	# far arm swings opposite the lock arm
	c.save(); c.translate(-0.14 * r, -0.48 * r); c.rotate(0.25 - P.arm * 0.7 - st * 0.4)
	sleeve(c, r, 0.42 * r, 0.15 * r, sh(jac, -0.3), skin)
	c.restore()
	# insulated delivery box on the back
	var bob: float = absf(sin(P.w * TAU)) * 0.05 * r if P.w != null else (absf(sin(u * TAU * 2.0 - 0.8)) * 0.035 * r if idle else 0.0)
	var bw := (0.6 if lv >= 2 else 0.54) * r
	var bh := (0.64 if lv >= 2 else 0.58) * r
	var bx := -0.22 * r - bw
	var by := -0.8 * r - bob
	var boxc := Color("#26262f") if lv == 3 else sh(jac, 0.12)
	var box := func(): c.begin(); c.round_rect(bx, by, bw, bh, 0.07 * r)
	form(c, box, boxc, bx + bw * 0.5, by + bh * 0.5, 0.42 * r, {"spec": false})
	c.save(); box.call(); c.clip()
	c.fill_rect(bx, by + 0.13 * r, bw, 0.035 * r, sh(boxc, -0.35))
	if lv >= 2: c.fill_rect(bx, by + bh * 0.68, bw, 0.06 * r, neon if lv == 3 else Color("#e8f2f6"))
	c.restore()
	# logo: a bolt in a ring
	var lx := bx + bw * 0.5
	var ly := by + bh * 0.42
	var logo := neon if lv == 3 else (Color("#f2efe6") if lv == 2 else INK)
	if lv == 3: c.glow(lx, ly, 0.22 * r, neon, 0.5 + 0.2 * sin(t * TAU))
	c.begin(); c.circle(lx, ly, 0.12 * r); c.stroke(logo, maxf(1.0, 0.03 * r))
	c.begin(); c.move(lx + 0.03 * r, ly - 0.09 * r); c.line_to(lx - 0.05 * r, ly + 0.01 * r); c.line_to(lx + 0.01 * r, ly + 0.01 * r); c.line_to(lx - 0.03 * r, ly + 0.09 * r); c.line_to(lx + 0.06 * r, ly - 0.02 * r); c.line_to(lx, ly - 0.02 * r); c.close(); c.fill(logo)
	# torso: zip jacket
	var tor := func(): c.begin(); c.move(-0.28 * r, -0.6 * r); c.line_to(0.27 * r, -0.6 * r); c.line_to(0.31 * r, 0.3 * r); c.line_to(-0.31 * r, 0.3 * r); c.close()
	form(c, tor, jac, 0, -0.15 * r, 0.55 * r)
	c.save(); tor.call(); c.clip()
	c.fill_rect(0.09 * r, -0.6 * r, 0.035 * r, 0.9 * r, trim)
	c.fill_rect(-0.4 * r, 0.17 * r, 0.8 * r, 0.07 * r, sh(jac, -0.3))
	if lv == 1: c.fill_rect(-0.4 * r, -0.22 * r, 0.8 * r, 0.05 * r, Color("#2a2a30"))
	if lv == 3: c.fill_rect(-0.4 * r, -0.22 * r, 0.8 * r, 0.035 * r, neon)
	c.restore()
	line(c, 0.05 * r, Color("#2a2a30"), func(): c.move(-0.26 * r, -0.62 * r); c.quad(-0.05 * r, -0.66 * r, 0.12 * r, -0.4 * r))
	head_push(c, r, P)
	var hx := 0.06 * r
	var hy := -0.86 * r
	head(c, r, hx, hy, 0.22 * r, 0.24 * r, skin)
	if lv < 3:
		# backwards cap, visor out the back
		var capc := Color("#1f8a44") if lv == 2 else Color("#2a4fa0")
		form(c, func(): c.begin(); c.move(hx - 0.18 * r, hy - 0.13 * r); c.line_to(hx - 0.44 * r, hy - 0.08 * r); c.quad(hx - 0.47 * r, hy - 0.02 * r, hx - 0.4 * r, hy - 0.01 * r); c.line_to(hx - 0.14 * r, hy - 0.04 * r); c.close(), sh(capc, -0.15), hx - 0.3 * r, hy - 0.07 * r, 0.15 * r, {"spec": false, "lw": LW * 0.8})
		form(c, func(): c.begin(); c.ellipse(hx - 0.01 * r, hy - 0.06 * r, 0.24 * r, 0.21 * r, 0, PI * 0.98, TAU * 1.02); c.close(), capc, hx, hy - 0.16 * r, 0.24 * r, {"spec": false})
		eyes(c, [[hx + 0.13 * r, hy + 0.0]], 0.055 * r, P)
	else:
		# aero helmet with a neon stripe and a mirrored visor
		var hel := func(): c.begin(); c.move(hx + 0.24 * r, hy - 0.05 * r); c.quad(hx + 0.22 * r, hy - 0.31 * r, hx - 0.06 * r, hy - 0.31 * r); c.quad(hx - 0.36 * r, hy - 0.27 * r, hx - 0.52 * r, hy - 0.08 * r); c.quad(hx - 0.3 * r, hy - 0.02 * r, hx - 0.2 * r, hy + 0.03 * r); c.close()
		form(c, hel, Color("#1d1d28"), hx - 0.1 * r, hy - 0.16 * r, 0.3 * r)
		c.save(); hel.call(); c.clip()
		line(c, 0.035 * r, neon, func(): c.move(hx - 0.52 * r, hy - 0.11 * r); c.quad(hx - 0.1 * r, hy - 0.33 * r, hx + 0.26 * r, hy - 0.17 * r))
		c.restore()
		if P.hurt > 0.35:
			eyes(c, [[hx + 0.13 * r, hy + 0.0]], 0.055 * r, P)
		else:
			var vis := func(): c.begin(); c.move(hx + 0.02 * r, hy - 0.08 * r); c.line_to(hx + 0.27 * r, hy - 0.07 * r); c.quad(hx + 0.29 * r, hy + 0.03 * r, hx + 0.2 * r, hy + 0.05 * r); c.line_to(hx + 0.04 * r, hy + 0.03 * r); c.close()
			vis.call(); c.lin_grad(hx, 0, hx + 0.28 * r, 0, neon, Color("#33f0ff")); c.fill(Color.WHITE); c.no_grad(); c.stroke(INK, LW * 0.9)
			c.save(); vis.call(); c.clip(); c.fill_rect(hx + 0.08 * r, hy - 0.1 * r, 0.03 * r, 0.2 * r, Color(1, 1, 1, 0.6)); c.restore()
	if lv < 3: brow(c, hx + 0.13 * r, hy - 0.085 * r, 0.16 * r, 0.8 if P.act != 0 else 0.2)
	c.begin(); c.move(hx + 0.1 * r, hy + 0.13 * r); c.quad(hx + 0.17 * r, hy + 0.16 * r, hx + 0.22 * r, hy + 0.11 * r); c.stroke(INK, LW * 0.8)
	if lv == 2:
		# headphones around the neck
		line(c, 0.04 * r, Color("#2a2a30"), func(): c.move(hx - 0.14 * r, hy + 0.22 * r); c.quad(hx - 0.02 * r, hy + 0.34 * r, hx + 0.12 * r, hy + 0.25 * r))
		oval(c, hx - 0.14 * r, hy + 0.2 * r, 0.06 * r, 0.075 * r, Color("#2a2a30"), 0.0, {"spec": false, "lw": LW * 0.8})
	c.restore()
	# near arm swinging a bike U-lock
	var ka := courier_ang(P)
	# the lock swings from the hand, lagging the bounce or the stride
	var swing: float = sin(u * TAU * 2.0 - 1.4) * 0.22 if idle else (sin(P.w * TAU - 1.0) * 0.2 if P.w != null else 0.0)
	c.save(); c.translate(0.12 * r, -0.48 * r); c.rotate(ka)
	c.save(); c.translate(0, 0.4 * r); c.rotate(swing)
	var uw := (0.12 if lv == 1 else 0.14) * r
	var ul := (0.5 if lv == 1 else 0.6) * r
	var steel := neon if lv == 3 else Color("#c3cbd6")
	if lv == 3: c.glow(0, ul * 0.6, 0.45 * r, neon, 0.35 + 0.2 * sin(t * TAU) + st * 0.4)
	c.begin(); c.move(-uw, 0.0); c.line_to(-uw, ul); c.arc(0, ul, uw, PI, 0, true); c.line_to(uw, 0.0)
	c.stroke(INK, 0.075 * r + LW * 2.0)
	c.stroke(steel, 0.075 * r)
	var lockc := Color("#ffd23a") if lv == 1 else Color("#2a2a30")
	form(c, func(): c.begin(); c.round_rect(-uw - 0.07 * r, -0.07 * r, uw * 2.0 + 0.14 * r, 0.14 * r, 0.05 * r), lockc, 0, 0, 0.15 * r, {"spec": false, "lw": LW * 0.85})
	if lv >= 2: c.fill_rect(-uw - 0.03 * r, -0.015 * r, uw * 2.0 + 0.06 * r, 0.03 * r, neon if lv == 3 else Color("#ff8a1f"))
	c.restore()
	sleeve(c, r, 0.4 * r, 0.15 * r, jac, skin)
	c.restore()
	c.restore()

# ---------------- Байкер / Biker ----------------
static func _wheel(c: Cv, x: float, y: float, R: float, a: float, hub: Color) -> void:
	c.begin(); c.circle(x, y, R); c.fill(Color("#1d1d22")); c.stroke(INK, LW)
	c.begin(); c.circle(x, y, R * 0.7); c.fill(Color("#3a3d46"))
	c.begin()
	for k in 6:
		var aa := a + k * PI / 3.0
		c.move(x + cos(aa) * R * 0.14, y + sin(aa) * R * 0.14); c.line_to(x + cos(aa) * R * 0.68, y + sin(aa) * R * 0.68)
	c.stroke(Color("#d7dde6"), maxf(1.0, R * 0.07))
	c.begin(); c.circle(x, y, R * 0.7); c.stroke(Color("#d7dde6"), maxf(1.0, R * 0.09))
	c.begin(); c.circle(x, y, R * 0.2); c.fill(hub); c.stroke(INK, LW * 0.7)

static func d_biker(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var paint := Color("#f2c14e") if lv == 3 else (Color("#2b2c34") if lv == 2 else Color("#c8322b"))
	var chrome := Color("#d7dde6")
	var leather := Color("#2a2a30") if lv >= 2 else Color("#8a5530")
	var skin := Color("#e0a77e")
	var beard := Color("#c4622d") if lv == 3 else (Color("#3a2a1a") if lv == 2 else Color("#7a5232"))
	var t: float = P.t
	var ride: bool = P.w != null
	var wa := biker_wheelie(P)
	c.save()
	if not ride: c.translate(0, sin(t * 7.0 * PI) * 0.006 * r)
	# wheelie pivots on the rear tyre
	c.translate(-0.8 * r, r); c.rotate(-wa); c.translate(0.8 * r, -r)
	var spin: float = (P.w * TAU / 3.0) if ride else 0.0
	var rw := 0.34 * r
	var fw := 0.31 * r
	var RX := -0.8 * r
	var RY := r - rw
	var FX := 0.98 * r
	var FY := r - fw
	# exhaust, rear wheel, frame
	line(c, 0.07 * r, chrome, func(): c.move(0.0, 0.52 * r); c.line_to(-1.12 * r, 0.6 * r))
	form(c, func(): c.begin(); c.round_rect(-1.24 * r, 0.53 * r, 0.18 * r, 0.13 * r, 0.05 * r), sh(chrome, -0.15), -1.15 * r, 0.6 * r, 0.09 * r, {"spec": false, "lw": LW * 0.8})
	_wheel(c, RX, RY, rw, spin, paint)
	line(c, 0.06 * r, sh(paint, -0.3), func(): c.move(RX, RY); c.line_to(-0.22 * r, 0.3 * r); c.line_to(0.2 * r, 0.56 * r); c.close())
	line(c, 0.05 * r, sh(chrome, -0.25), func(): c.move(0.5 * r, -0.1 * r); c.line_to(FX - 0.04 * r, FY))
	_wheel(c, FX, FY, fw, spin * rw / fw, paint)
	line(c, 0.055 * r, chrome, func(): c.move(0.56 * r, -0.1 * r); c.line_to(FX + 0.02 * r, FY))
	line(c, 0.06 * r, paint, func(): c.arc(FX, FY, fw + 0.06 * r, PI * 1.2, PI * 1.85))
	line(c, 0.07 * r, paint, func(): c.arc(RX, RY, rw + 0.06 * r, PI * 1.05, PI * 1.6))
	# V-twin
	for k in 2:
		var ex := -0.08 * r + k * 0.2 * r
		form(c, func(): c.begin(); c.round_rect(ex, 0.14 * r, 0.15 * r, 0.24 * r, 0.04 * r), chrome, ex + 0.075 * r, 0.26 * r, 0.12 * r, {"spec": false, "lw": LW * 0.8})
		for f in 3:
			c.fill_rect(ex - 0.01 * r, 0.19 * r + f * 0.055 * r, 0.17 * r, 0.02 * r, Color("#8b929e"))
	form(c, func(): c.begin(); c.round_rect(-0.12 * r, 0.36 * r, 0.44 * r, 0.24 * r, 0.06 * r), sh(chrome, -0.3), 0.1 * r, 0.48 * r, 0.22 * r, {"spec": false})
	# seat
	form(c, func(): c.begin(); c.move(-0.54 * r, 0.26 * r); c.quad(-0.46 * r, 0.12 * r, -0.22 * r, 0.16 * r); c.line_to(0.02 * r, 0.19 * r); c.line_to(0.02 * r, 0.27 * r); c.line_to(-0.5 * r, 0.31 * r); c.close(), Color("#1d1d22"), -0.24 * r, 0.21 * r, 0.22 * r, {"spec": false})
	# tank with paint job
	var tank := func(): c.begin(); c.move(-0.04 * r, 0.25 * r); c.quad(-0.02 * r, 0.04 * r, 0.24 * r, 0.02 * r); c.quad(0.5 * r, 0.0, 0.55 * r, 0.12 * r); c.quad(0.3 * r, 0.28 * r, -0.04 * r, 0.25 * r); c.close()
	form(c, tank, paint, 0.25 * r, 0.12 * r, 0.3 * r)
	c.save(); tank.call(); c.clip()
	if lv == 2:
		for k in 3:
			var fx := 0.06 * r + k * 0.13 * r
			c.begin(); c.move(fx - 0.06 * r, 0.26 * r); c.quad(fx + 0.02 * r, 0.12 * r, fx + 0.16 * r, 0.08 * r); c.quad(fx + 0.06 * r, 0.16 * r, fx + 0.06 * r, 0.26 * r); c.close()
			c.fill(Color("#ff8a1f") if k % 2 == 0 else Color("#ffd23a"))
	elif lv == 3:
		c.fill_rect(-0.1 * r, 0.1 * r, 0.7 * r, 0.03 * r, Color("#8a5a10"))
		star(c, 0.3 * r, 0.1 * r, 0.07 * r, 5, Color("#fff3c4"))
	else:
		c.fill_rect(-0.1 * r, 0.12 * r, 0.7 * r, 0.04 * r, Color("#f2efe6"))
	c.restore()
	# ape-hanger bars + headlight
	line(c, 0.045 * r, chrome, func(): c.move(0.54 * r, -0.08 * r); c.line_to(0.5 * r, -0.5 * r); c.line_to(0.34 * r, -0.57 * r))
	form(c, E(c, 0.66 * r, -0.03 * r, 0.09 * r, 0.1 * r), chrome, 0.66 * r, -0.03 * r, 0.1 * r, {"spec": false, "lw": LW * 0.8})
	c.glow(0.72 * r, -0.03 * r, 0.2 * r, Color(1, 0.95, 0.7), 0.5)
	dot(c, 0.7 * r, -0.03 * r, 0.05 * r, Color("#fff6c8"))
	# rider: far arm, torso, head, near leg, near arm
	torso_push(c, r, P)
	limb(c, r, -0.18 * r, -0.5 * r, 0.3 * r, -0.6 * r, 0.15 * r, sh(leather, -0.2), Color("#1d1d22"), 0.12)
	var tor := func(): c.begin(); c.move(-0.44 * r, -0.62 * r); c.line_to(0.06 * r, -0.6 * r); c.line_to(0.08 * r, 0.2 * r); c.line_to(-0.4 * r, 0.22 * r); c.close()
	form(c, tor, leather, -0.17 * r, -0.2 * r, 0.5 * r)
	c.save(); tor.call(); c.clip()
	if lv == 1:
		c.fill_rect(-0.1 * r, -0.62 * r, 0.06 * r, 0.84 * r, Color("#3a2416"))
	else:
		# vest patch: a winged wheel
		c.begin(); c.circle(-0.28 * r, -0.28 * r, 0.1 * r); c.fill(GOLD if lv == 3 else Color("#c8322b")); c.stroke(INK, LW * 0.6)
		c.begin(); c.move(-0.38 * r, -0.3 * r); c.line_to(-0.48 * r, -0.36 * r); c.line_to(-0.44 * r, -0.26 * r); c.close(); c.fill(Color("#f2efe6"))
	c.restore()
	head_push(c, r, P)
	var hx := -0.1 * r
	var hy := -0.86 * r
	head(c, r, hx, hy, 0.24 * r, 0.25 * r, skin)
	# big beard
	var bd := func():
		c.begin(); c.move(hx - 0.02 * r, hy + 0.06 * r); c.quad(hx + 0.12 * r, hy + 0.15 * r, hx + 0.27 * r, hy + 0.08 * r); c.quad(hx + 0.27 * r, hy + 0.28 * r, hx + 0.12 * r, hy + 0.38 * r); c.quad(hx - 0.02 * r, hy + 0.32 * r, hx - 0.02 * r, hy + 0.06 * r); c.close()
	form(c, bd, beard, hx + 0.12 * r, hy + 0.2 * r, 0.22 * r, {"spec": false})
	if lv == 3:
		for k in 2:
			var bx := hx + (0.04 + k * 0.14) * r
			line(c, 0.05 * r, beard, func(): c.move(bx, hy + 0.36 * r); c.line_to(bx + 0.02 * r, hy + 0.56 * r))
			dot(c, bx + 0.02 * r, hy + 0.5 * r, 0.03 * r, GOLD)
	oval(c, hx + 0.25 * r, hy + 0.02 * r, 0.06 * r, 0.05 * r, sh(skin, -0.12), 0.0, {"spec": false, "lw": LW * 0.7})
	if lv == 1:
		form(c, func(): c.begin(); c.ellipse(hx, hy - 0.06 * r, 0.26 * r, 0.22 * r, 0, PI * 0.98, TAU * 1.02); c.close(), Color("#6b4a2a"), hx, hy - 0.16 * r, 0.26 * r, {"spec": false})
		line(c, 0.04 * r, Color("#2a2a30"), func(): c.move(hx - 0.25 * r, hy - 0.08 * r); c.line_to(hx + 0.24 * r, hy - 0.12 * r))
		for gx in [hx + 0.03 * r, hx + 0.19 * r]:
			c.begin(); c.circle(gx, hy - 0.15 * r, 0.075 * r); c.fill(Color("#9fd7ff")); c.stroke(INK, LW * 0.55)
			dot(c, gx - 0.02 * r, hy - 0.17 * r, 0.022 * r, Color.WHITE)
		eyes(c, [[hx + 0.15 * r, hy - 0.01 * r]], 0.05 * r, P)
	elif lv == 2:
		form(c, func(): c.begin(); c.ellipse(hx, hy - 0.06 * r, 0.26 * r, 0.2 * r, 0, PI, TAU); c.close(), Color("#c8322b"), hx, hy - 0.15 * r, 0.26 * r, {"spec": false})
		for k in 4: dot(c, hx - 0.15 * r + k * 0.1 * r, hy - 0.14 * r + (k % 2) * 0.04 * r, 0.02 * r, Color("#f2efe6"))
		form(c, func(): c.begin(); c.move(hx - 0.24 * r, hy - 0.1 * r); c.line_to(hx - 0.4 * r, hy - 0.02 * r); c.line_to(hx - 0.34 * r, hy + 0.06 * r); c.close(), Color("#a8281f"), hx - 0.32 * r, hy - 0.02 * r, 0.08 * r, {"spec": false, "lw": LW * 0.7})
		form(c, func(): c.begin(); c.round_rect(hx + 0.04 * r, hy - 0.06 * r, 0.26 * r, 0.09 * r, 0.04 * r), Color("#111111"), hx + 0.17 * r, hy - 0.02 * r, 0.14 * r, {"spec": false, "lw": LW * 0.8})
		c.fill_rect(hx + 0.08 * r, hy - 0.045 * r, 0.04 * r, 0.025 * r, Color(1, 1, 1, 0.6))
	else:
		# horned helmet
		for s in [-1.0, 1.0]:
			var bx: float = hx + s * 0.2 * r
			form(c, func(): c.begin(); c.move(bx - 0.05 * r, hy - 0.14 * r); c.quad(bx + s * 0.22 * r, hy - 0.2 * r, bx + s * 0.2 * r, hy - 0.48 * r); c.quad(bx + s * 0.08 * r, hy - 0.26 * r, bx + 0.05 * r * -s, hy - 0.22 * r); c.close(), Color("#f2efe6"), bx + s * 0.1 * r, hy - 0.28 * r, 0.12 * r, {"spec": false, "lw": LW * 0.8})
		form(c, func(): c.begin(); c.ellipse(hx, hy - 0.05 * r, 0.27 * r, 0.24 * r, 0, PI * 0.98, TAU * 1.02); c.close(), Color("#c3cbd6"), hx, hy - 0.16 * r, 0.27 * r)
		c.fill_rect(hx - 0.27 * r, hy - 0.09 * r, 0.54 * r, 0.04 * r, GOLD)
		eyes(c, [[hx + 0.15 * r, hy - 0.0 * r]], 0.05 * r, P)
	c.restore()
	# near leg on the forward peg
	limb(c, r, -0.16 * r, 0.18 * r, 0.26 * r, 0.12 * r, 0.2 * r, Color("#3b4a7a") if lv == 1 else Color("#22232a"), Color("#3b4a7a") if lv == 1 else Color("#22232a"), 0.0)
	line(c, 0.18 * r, Color("#3b4a7a") if lv == 1 else Color("#22232a"), func(): c.move(0.26 * r, 0.12 * r); c.line_to(0.36 * r, 0.48 * r))
	form(c, func(): c.begin(); c.round_rect(0.28 * r, 0.46 * r, 0.24 * r, 0.12 * r, 0.04 * r), Color("#16171c"), 0.4 * r, 0.52 * r, 0.12 * r, {"spec": false, "lw": LW * 0.8})
	# near arm to the grip
	limb(c, r, 0.0, -0.5 * r, 0.36 * r, -0.56 * r, 0.16 * r, leather, Color("#1d1d22"), 0.14)
	c.restore()
	c.restore()

static func biker_wheelie(P: Dictionary) -> float:
	return (0.3 * -P.act) if P.act < 0 else (-0.04 * P.act)

# ---------------- Хакер / Hacker (summons drones) ----------------
## Хакер idle: winds up over the keyboard (u 0.53..0.71) and slams Enter at 0.75.
static func hacker_enter(u: float) -> float:
	if u < 0.53 or u >= 0.73: return 0.0
	return eo(minf(1.0, (u - 0.53) / 0.16))

static func hacker_slam(u: float) -> float:
	return env(u, 0.71, 0.75, 0.76, 0.86)

static func d_hacker(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var hood := Color("#1b1d24") if lv == 3 else (Color("#2f6b45") if lv == 2 else Color("#7b8190"))
	var glw := Color("#33f0ff") if lv == 3 else (Color("#5dff7a") if lv == 2 else Color("#9fe6ff"))
	var skin := Color("#d9a37c")
	var t: float = P.t
	var up: float = -P.act if P.act < 0 else 0.0
	var st: float = P.act if P.act > 0 else 0.0
	var idle: bool = P.anim == "idle"
	var u := idle_u(P)
	var ent := hacker_enter(u) if idle else 0.0
	var imp := hacker_slam(u) if idle else 0.0
	var typing: bool = P.act == 0 and ent == 0.0
	# screen light on the face flickers while he types and flares on Enter
	var flick: float = (0.07 * sin(t * 41.0) + 0.05 * sin(t * 23.0 + 1.0)) if typing else 0.0
	legs(c, r, P, Color("#22232a") if lv == 3 else Color("#3b4a7a"), Color("#e9e4d8"), 0.15)
	torso_push(c, r, P)
	if lv >= 2:
		form(c, func(): c.begin(); c.round_rect(-0.58 * r, -0.56 * r, 0.3 * r, 0.62 * r, 0.1 * r), Color("#26272e"), -0.43 * r, -0.25 * r, 0.32 * r, {"spec": false})
		var tip := Vector2(-0.56 * r, -1.08 * r)
		line(c, 0.025 * r, Color("#8b929e"), func(): c.move(-0.48 * r, -0.54 * r); c.line_to(tip.x, tip.y))
		var on := fmod(t, 1.0) < 0.5
		c.glow(tip.x, tip.y, 0.14 * r, glw, 0.75 if on else 0.2)
		dot(c, tip.x, tip.y, 0.035 * r, glw if on else sh(glw, -0.5))
		if lv == 3:
			form(c, func(): c.begin(); c.ellipse(-0.36 * r, -0.62 * r, 0.13 * r, 0.06 * r, -0.5, 0, PI); c.close(), Color("#c3cbd6"), -0.36 * r, -0.62 * r, 0.1 * r, {"spec": false, "lw": LW * 0.7})
	# far arm types on the keyboard
	limb(c, r, -0.1 * r, -0.5 * r, 0.24 * r, -0.21 * r + (sin(t * 6.0 * PI + 1.5) * 0.015 * r if typing else imp * 0.015 * r), 0.14 * r, sh(hood, -0.25), skin, 0.15)
	var tor := func(): c.begin(); c.move(-0.32 * r, -0.58 * r); c.quad(-0.02 * r, -0.68 * r, 0.28 * r, -0.58 * r); c.line_to(0.34 * r, 0.3 * r); c.quad(0, 0.36 * r, -0.36 * r, 0.3 * r); c.close()
	form(c, tor, hood, 0, -0.15 * r, 0.6 * r)
	c.save(); tor.call(); c.clip()
	c.begin(); c.round_rect(-0.12 * r, -0.04 * r, 0.44 * r, 0.22 * r, 0.06 * r); c.fill(sh(hood, -0.15)); c.stroke(sh(hood, -0.4), LW * 0.6)
	c.fill_rect(-0.45 * r, 0.2 * r, 0.9 * r, 0.06 * r, sh(hood, -0.3))
	line(c, 0.015 * r, glw if lv == 3 else Color("#f2efe6"), func(): c.move(0.12 * r, -0.56 * r); c.line_to(0.14 * r, -0.32 * r))
	c.restore()
	head_push(c, r, P)
	var hx := 0.06 * r
	var hy := -0.86 * r
	form(c, E(c, hx - 0.06 * r, hy - 0.02 * r, 0.33 * r, 0.32 * r), hood, hx - 0.06 * r, hy - 0.02 * r, 0.33 * r, {"spec": false})
	var face := E(c, hx + 0.07 * r, hy + 0.03 * r, 0.19 * r, 0.21 * r)
	form(c, face, skin, hx + 0.07 * r, hy + 0.03 * r, 0.21 * r, {"spec": false})
	c.save(); face.call(); c.clip()
	c.begin(); c.circle(hx + 0.3 * r, hy + 0.12 * r, 0.24 * r); c.fill(Color(glw, 0.22 + st * 0.25 + flick + imp * 0.3), false)
	c.restore()
	c.begin(); c.ellipse(hx + 0.07 * r, hy + 0.03 * r, 0.21 * r, 0.23 * r, 0, PI * 0.42, PI * 1.62); c.stroke(INK, 0.06 * r + LW * 2.0)
	c.begin(); c.ellipse(hx + 0.07 * r, hy + 0.03 * r, 0.21 * r, 0.23 * r, 0, PI * 0.42, PI * 1.62); c.stroke(sh(hood, 0.12), 0.06 * r)
	var ex := hx + 0.16 * r
	var ey := hy + 0.0
	if lv == 1:
		if P.hurt > 0.35:
			eyes(c, [[ex, ey]], 0.05 * r, P)
		else:
			dot(c, ex + 0.01 * r, ey + 0.005 * r, 0.025 * r, INK)
		c.begin(); c.circle(ex, ey, 0.07 * r); c.fill(Color(0.8, 0.95, 1.0, 0.25)); c.stroke(INK, LW * 0.8)
		line(c, 0.012 * r, INK, func(): c.move(ex - 0.07 * r, ey - 0.01 * r); c.line_to(hx - 0.06 * r, ey - 0.03 * r))
	elif lv == 2:
		form(c, func(): c.begin(); c.round_rect(hx - 0.01 * r, ey - 0.06 * r, 0.29 * r, 0.1 * r, 0.04 * r), Color("#14161c"), hx + 0.13 * r, ey, 0.15 * r, {"spec": false, "lw": LW * 0.8})
		c.fill_rect(hx + 0.02 * r, ey - 0.02 * r, 0.24 * r, 0.025 * r, glw)
		c.glow(hx + 0.03 * r + fmod(t, 1.0) * 0.22 * r, ey - 0.01 * r, 0.09 * r, glw, 0.85)
	else:
		form(c, func(): c.begin(); c.round_rect(hx - 0.03 * r, ey - 0.1 * r, 0.34 * r, 0.17 * r, 0.05 * r), Color("#14161c"), hx + 0.14 * r, ey - 0.02 * r, 0.17 * r, {"lw": LW * 0.9})
		c.fill_rect(hx + 0.02 * r, ey - 0.03 * r, 0.27 * r, 0.03 * r, glw)
		c.glow(hx + 0.18 * r, ey - 0.02 * r, 0.22 * r, glw, 0.45 + 0.25 * sin(t * TAU))
	line(c, 0.016 * r, INK, func(): c.move(hx + 0.12 * r, hy + 0.15 * r); c.quad(hx + 0.17 * r, hy + 0.16 * r, hx + 0.21 * r, hy + 0.12 * r))
	c.restore()
	# laptop: keyboard, typing hand, then the lid seen from behind
	var lt := Color("#c9d3dc") if lv == 1 else Color("#2a2a30")
	# the laptop jolts when Enter is slammed
	c.save(); c.translate(0, imp * 0.025 * r)
	form(c, func(): c.begin(); c.move(0.14 * r, -0.17 * r); c.line_to(0.68 * r, -0.15 * r); c.line_to(0.72 * r, -0.07 * r); c.line_to(0.18 * r, -0.09 * r); c.close(), sh(lt, -0.15), 0.43 * r, -0.12 * r, 0.3 * r, {"spec": false, "lw": LW * 0.8})
	c.restore()
	# idle: the fist goes up over the screen, then comes down on Enter
	var hxp: float = 0.3 * r + up * 0.1 * r - st * 0.02 * r + ent * 0.15 * r
	var hyp: float = -0.21 * r - up * 0.64 * r - ent * 0.62 * r + imp * 0.02 * r + (sin(t * 6.0 * PI) * 0.02 * r if typing else 0.0)
	limb(c, r, 0.12 * r, -0.48 * r, hxp, hyp, 0.14 * r, hood, skin, -0.22)
	if up > 0.45:
		line(c, 0.03 * r, skin, func(): c.move(hxp + 0.01 * r, hyp - 0.02 * r); c.line_to(hxp + 0.03 * r, hyp - 0.13 * r))
	if imp > 0.3:
		star(c, hxp + 0.05 * r, hyp + 0.03 * r, 0.16 * r * imp, 4, Color("#fffbe0"), true)
	c.save(); c.translate(0, imp * 0.025 * r); c.rotate(-imp * 0.04)
	var lid := func(): c.begin(); c.move(0.42 * r, -0.15 * r); c.line_to(0.7 * r, -0.13 * r); c.line_to(0.63 * r, -0.66 * r); c.line_to(0.36 * r, -0.68 * r); c.close()
	form(c, lid, lt, 0.53 * r, -0.4 * r, 0.32 * r)
	var lgx := 0.53 * r
	var lgy := -0.41 * r
	if lv == 1:
		if imp > 0.0: c.glow(lgx, lgy, 0.28 * r, glw, imp * 0.8)
		c.begin(); c.round_rect(lgx - 0.1 * r, lgy - 0.06 * r, 0.2 * r, 0.12 * r, 0.03 * r); c.fill(Color("#2a2a30"))
		c.text("</>", lgx, lgy + 0.04 * r, 0.11 * r, Color("#9fe6ff"))
	else:
		c.glow(lgx, lgy, 0.24 * r, glw, 0.55 + 0.25 * sin(t * TAU) + st * 0.4 + imp * 0.45)
		c.begin(); c.circle(lgx, lgy, 0.08 * r); c.stroke(glw, maxf(1.0, 0.03 * r))
		dot(c, lgx, lgy, 0.03 * r, glw)
		if lv == 3:
			for k in 3:
				var a := k * TAU / 3.0 + t * PI
				dot(c, lgx + cos(a) * 0.13 * r, lgy + sin(a) * 0.13 * r, 0.02 * r, glw)
	c.restore()
	if idle:
		# bits of data drift up off the screen; a burst on Enter
		var nb := 1 + lv
		for k in nb:
			var ph := fposmod(u * 2.0 + float(k) / nb, 1.0)
			var al := minf(1.0, ph * 6.0) * (1.0 - ph)
			var bx := 0.44 * r + float(k % 3) * 0.08 * r + sin(ph * 5.0 + k) * 0.03 * r
			var by := -0.74 * r - ph * 0.5 * r
			c.begin(); c.rect(bx - 0.04 * r, by - 0.04 * r, 0.08 * r, 0.08 * r); c.fill(Color(glw, al * 0.95))
		if imp > 0.2:
			for k in 4:
				var a := -2.4 + k * 0.45
				var d := (0.2 + (1.0 - imp) * 0.25) * r
				c.begin(); c.rect(0.53 * r + cos(a) * d - 0.035 * r, -0.66 * r + sin(a) * d - 0.035 * r, 0.07 * r, 0.07 * r); c.fill(Color(glw, imp))
	c.restore()

# ---------------- Физрук / Gym Coach ----------------
## Физрук idle loop: a dip and a toss (u 0..0.15), the ball flies until 0.45
## and is caught, then the whistle goes to the mouth (u 0.6..0.9).
const COACH_FLY := [0.15, 0.45]

static func coach_ang(P: Dictionary) -> float:
	var G: float = -0.62 + P.arm * 0.5
	var p = P.ap
	if p == null:
		if P.anim != "idle": return G
		var u := idle_u(P)
		if u < 0.07: return lerpf(G, G + 0.14, eio(u / 0.07))
		if u < 0.15: return lerpf(G + 0.14, -1.3, eo((u - 0.07) / 0.08))
		if u < 0.45: return lerpf(-1.3, -1.05, eio((u - 0.15) / 0.3))
		if u < 0.58: return lerpf(-1.05, G, eio((u - 0.45) / 0.13))
		return G
	if p < 0.42: return lerpf(G, 2.7, eio(p / 0.42))
	if p < 0.54: return lerpf(2.7, -1.6, eo((p - 0.42) / 0.12))
	if p < 0.7: return -1.6 + sin((p - 0.54) / 0.16 * PI) * 0.1
	return lerpf(-1.6, G, eio((p - 0.7) / 0.3))

## Where the coach's hand holds the ball for arm angle ka (torso space).
static func coach_hand(ka: float, r: float) -> Vector2:
	return Vector2(0.12 * r - sin(ka) * 0.58 * r, -0.48 * r + cos(ka) * 0.58 * r)

static func d_coach(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var suit := Color("#1d1d28") if lv == 3 else (Color("#d13a2e") if lv == 2 else Color("#2f5fd1"))
	var stripe := GOLD if lv == 3 else Color("#f2efe6")
	var skin := Color("#e8b48f")
	var hair := Color("#4a2e1e")
	var t: float = P.t
	var idle: bool = P.anim == "idle"
	var u := idle_u(P)
	var fly: bool = idle and u > COACH_FLY[0] and u < COACH_FLY[1]
	var blow: bool = idle and env(u, 0.6, 0.66, 0.82, 0.9) > 0.5
	# high knees on the march
	legs(c, r, P, suit, Color("#f4f4f4"), 0.17, 0.07, 0.21)
	torso_push(c, r, P)
	# tracksuit top with a belly
	var tor := func(): c.begin(); c.move(-0.34 * r, -0.6 * r); c.line_to(0.2 * r, -0.6 * r); c.quad(0.68 * r, -0.12 * r, 0.38 * r, 0.32 * r); c.line_to(-0.38 * r, 0.32 * r); c.close()
	form(c, tor, suit, 0.04 * r, -0.15 * r, 0.62 * r)
	c.save(); tor.call(); c.clip()
	c.fill_rect(0.04 * r, -0.6 * r, 0.03 * r, 0.9 * r, stripe)
	c.fill_rect(-0.45 * r, 0.18 * r, 0.95 * r, 0.08 * r, sh(suit, -0.3))
	c.restore()
	form(c, func(): c.begin(); c.round_rect(-0.2 * r, -0.66 * r, 0.4 * r, 0.12 * r, 0.05 * r), sh(suit, -0.15), 0, -0.6 * r, 0.2 * r, {"spec": false, "lw": LW * 0.8})
	# whistle on a cord: swings with the march, goes up to the mouth in idle
	var wc := GOLD if lv == 3 else Color("#c3cbd6")
	var cord := Color("#e0443e") if lv < 3 else GOLD
	if blow:
		line(c, 0.014 * r, cord, func(): c.move(-0.06 * r, -0.62 * r); c.quad(0.16 * r, -0.56 * r, 0.28 * r, -0.7 * r))
	else:
		var sw: float = sin(P.w * TAU) * 0.035 * r if P.w != null else 0.0
		var up: float = absf(sin(P.w * TAU)) * 0.025 * r if P.w != null else 0.0
		line(c, 0.014 * r, cord, func(): c.move(-0.06 * r, -0.62 * r); c.quad(0.04 * r - sw, -0.4 * r, 0.2 * r - sw, -0.36 * r - up))
		form(c, func(): c.begin(); c.round_rect(0.17 * r - sw, -0.4 * r - up, 0.14 * r, 0.07 * r, 0.03 * r), wc, 0.24 * r - sw, -0.37 * r - up, 0.07 * r, {"spec": false, "lw": LW * 0.7})
		oval(c, 0.2 * r - sw, -0.33 * r - up, 0.05 * r, 0.05 * r, wc, 0.0, {"spec": false, "lw": LW * 0.7})
	# megaphone (lv3) slung on the hip
	if lv == 3:
		c.save(); c.translate(-0.3 * r, 0.06 * r); c.rotate(0.5)
		form(c, func(): c.begin(); c.move(0.0, -0.06 * r); c.line_to(0.34 * r, -0.16 * r); c.line_to(0.34 * r, 0.16 * r); c.line_to(0.0, 0.06 * r); c.close(), Color("#f2efe6"), 0.17 * r, 0, 0.18 * r, {"lw": LW * 0.85})
		c.fill_rect(0.26 * r, -0.14 * r, 0.05 * r, 0.28 * r, Color("#e0443e"))
		form(c, func(): c.begin(); c.round_rect(-0.03 * r, 0.02 * r, 0.08 * r, 0.16 * r, 0.03 * r), Color("#2a2a30"), 0.01 * r, 0.1 * r, 0.08 * r, {"spec": false, "lw": LW * 0.7})
		c.restore()
	head_push(c, r, P)
	var hx := 0.07 * r
	var hy := -0.86 * r
	if lv == 1:
		form(c, func(): c.begin(); c.ellipse(hx - 0.08 * r, hy - 0.02 * r, 0.2 * r, 0.2 * r, 0, PI * 0.55, PI * 1.25); c.close(), hair, hx - 0.15 * r, hy, 0.18 * r, {"spec": false})
	head(c, r, hx, hy, 0.24 * r, 0.25 * r, skin)
	if lv == 1:
		form(c, func(): c.begin(); c.ellipse(hx - 0.05 * r, hy + 0.0, 0.2 * r, 0.21 * r, 0, PI * 0.6, PI * 1.15); c.line_to(hx - 0.1 * r, hy - 0.05 * r); c.close(), hair, hx - 0.18 * r, hy, 0.12 * r, {"spec": false, "lw": LW * 0.8})
	elif lv == 2:
		var capc := Color("#d13a2e")
		form(c, func(): c.begin(); c.ellipse(hx, hy - 0.06 * r, 0.25 * r, 0.21 * r, 0, PI * 0.98, TAU * 1.02); c.close(), capc, hx, hy - 0.16 * r, 0.25 * r, {"spec": false})
		c.fill_rect(hx - 0.04 * r, hy - 0.27 * r, 0.06 * r, 0.21 * r, Color("#f2efe6"))
		form(c, func(): c.begin(); c.move(hx + 0.16 * r, hy - 0.09 * r); c.line_to(hx + 0.42 * r, hy - 0.05 * r); c.quad(hx + 0.44 * r, hy - 0.0, hx + 0.38 * r, hy + 0.0); c.line_to(hx + 0.14 * r, hy - 0.03 * r); c.close(), sh(capc, -0.15), hx + 0.3 * r, hy - 0.04 * r, 0.15 * r, {"spec": false, "lw": LW * 0.8})
	else:
		form(c, func(): c.begin(); c.ellipse(hx - 0.02 * r, hy - 0.06 * r, 0.25 * r, 0.2 * r, 0, PI * 0.95, TAU * 1.02); c.close(), hair, hx, hy - 0.15 * r, 0.25 * r, {"spec": false})
		c.save(); c.begin(); c.oval_path(hx, hy, 0.24 * r, 0.25 * r); c.clip(); c.fill_rect(hx - 0.3 * r, hy - 0.12 * r, 0.6 * r, 0.07 * r, GOLD); c.restore()
	if blow:
		# cheek puffed out round the whistle
		oval(c, hx + 0.16 * r, hy + 0.1 * r, 0.1 * r, 0.085 * r, sh(skin, 0.06), 0.0, {"lw": LW * 0.8})
	eyes(c, [[hx + 0.14 * r, hy - 0.01 * r]], 0.05 * r, P)
	brow(c, hx + 0.13 * r, hy - 0.09 * r, 0.2 * r, 1.0 if (P.act != 0 or blow) else 0.4)
	oval(c, hx + 0.25 * r, hy + 0.04 * r, 0.055 * r, 0.05 * r, sh(skin, -0.1), 0.0, {"spec": false, "lw": LW * 0.7})
	# big moustache; cheeks puff on the throw
	form(c, func(): c.begin(); c.move(hx + 0.1 * r, hy + 0.12 * r); c.quad(hx + 0.2 * r, hy + 0.07 * r, hx + 0.3 * r, hy + 0.11 * r); c.quad(hx + 0.27 * r, hy + 0.17 * r, hx + 0.2 * r, hy + 0.14 * r); c.quad(hx + 0.14 * r, hy + 0.17 * r, hx + 0.1 * r, hy + 0.12 * r); c.close(), Color("#6b4630") if lv < 3 else Color("#3a2416"), hx + 0.2 * r, hy + 0.13 * r, 0.1 * r, {"spec": false, "lw": LW * 0.6})
	if blow:
		# whistle in the teeth, a shrill blast out front
		var mx := hx + 0.24 * r
		var my := hy + 0.16 * r
		form(c, func(): c.begin(); c.round_rect(mx - 0.02 * r, my - 0.04 * r, 0.19 * r, 0.08 * r, 0.035 * r), wc, mx + 0.07 * r, my, 0.09 * r, {"spec": false, "lw": LW * 0.7})
		oval(c, mx + 0.13 * r, my + 0.045 * r, 0.06 * r, 0.055 * r, wc, 0.0, {"spec": false, "lw": LW * 0.7})
		var j := 0.035 * r * float(int(floor(t * 8.0)) % 2)
		for k in 2:
			c.begin(); c.arc(mx + 0.18 * r, my - 0.01 * r, (0.1 + k * 0.1) * r + j, -0.85, 0.75); c.stroke(Color(1, 1, 1, 0.95), maxf(1.2, 0.04 * r))
	c.restore()
	# throwing arm with the dodgeball
	var ka := coach_ang(P)
	var bc := Color("#2a2a30") if lv == 3 else Color("#e0443e")
	var seam := GOLD if lv == 3 else sh(bc, -0.35)
	c.save(); c.translate(0.12 * r, -0.48 * r); c.rotate(ka)
	sleeve(c, r, 0.42 * r, 0.17 * r, suit, skin)
	c.begin(); c.move(0.015 * r, 0.0); c.line_to(0.015 * r, 0.3 * r); c.stroke(stripe, maxf(1.0, 0.03 * r))
	var hold: bool = (P.ap == null or P.ap < 0.5 or P.ap > 0.82) and not fly
	if hold:
		form(c, E(c, 0.0, 0.58 * r, 0.19 * r, 0.19 * r), bc, 0.0, 0.58 * r, 0.19 * r)
		c.begin(); c.arc(0.0, 0.58 * r, 0.13 * r, -0.6, 1.6); c.stroke(seam, LW * 0.6)
	c.restore()
	if fly:
		# the ball up in the air, spinning, eyes on it
		var q: float = (u - COACH_FLY[0]) / (COACH_FLY[1] - COACH_FLY[0])
		var bp := coach_hand(-1.3, r).lerp(coach_hand(-1.05, r), q) + Vector2(0, -2.2 * r * q * (1.0 - q))
		form(c, E(c, bp.x, bp.y, 0.19 * r, 0.19 * r), bc, bp.x, bp.y, 0.19 * r)
		c.begin(); c.arc(bp.x, bp.y, 0.13 * r, -0.6 - q * 5.0, 1.6 - q * 5.0); c.stroke(seam, LW * 0.6)
	c.restore()

# ---------------- Папарацци / Paparazzo (stuns) ----------------
static func d_paparazzi(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var vest := Color("#2a2a30") if lv == 3 else (Color("#8c7a52") if lv == 2 else Color("#b59a6a"))
	var shirt := Color("#e9e4f2") if lv == 3 else (Color("#6aa7d8") if lv == 2 else Color("#f2efe6"))
	var skin := Color("#f0c8a0")
	var cam := Color("#d9a92e") if lv == 3 else Color("#26272e")
	var t: float = P.t
	var aim: float = absf(P.act)
	legs(c, r, P, Color("#4a4f5c"), Color("#3a2418"), 0.15)
	torso_push(c, r, P)
	var tor := func(): c.begin(); c.move(-0.29 * r, -0.6 * r); c.line_to(0.29 * r, -0.6 * r); c.line_to(0.33 * r, 0.3 * r); c.line_to(-0.33 * r, 0.3 * r); c.close()
	form(c, tor, shirt, 0, -0.15 * r, 0.55 * r)
	if lv == 2:
		c.save(); tor.call(); c.clip()
		for k in 6: c.fill_rect(-0.3 * r + k * 0.11 * r, -0.6 * r, 0.035 * r, 0.9 * r, Color("#4a86bb"))
		c.restore()
	# photographer vest with pockets
	var vp := func(): c.begin(); c.move(-0.31 * r, -0.6 * r); c.line_to(0.06 * r, -0.6 * r); c.line_to(0.12 * r, 0.32 * r); c.line_to(-0.34 * r, 0.32 * r); c.close()
	form(c, vp, vest, -0.1 * r, -0.12 * r, 0.5 * r)
	form(c, func(): c.begin(); c.move(0.2 * r, -0.58 * r); c.line_to(0.3 * r, -0.58 * r); c.line_to(0.34 * r, 0.32 * r); c.line_to(0.22 * r, 0.32 * r); c.close(), vest, 0.27 * r, -0.12 * r, 0.2 * r, {"spec": false})
	for pk in [[-0.27, -0.3], [-0.27, -0.02], [-0.08, -0.02]]:
		var px: float = pk[0] * r
		var py: float = pk[1] * r
		c.begin(); c.round_rect(px, py, 0.15 * r, 0.14 * r, 0.02 * r); c.fill(sh(vest, -0.12)); c.stroke(INK, LW * 0.5)
		c.fill_rect(px, py, 0.15 * r, 0.04 * r, sh(vest, -0.3))
	# lanyard + press badge
	line(c, 0.014 * r, Color("#e0443e"), func(): c.move(0.0, -0.6 * r); c.line_to(0.14 * r, -0.26 * r))
	form(c, func(): c.begin(); c.round_rect(0.06 * r, -0.27 * r, 0.17 * r, 0.12 * r, 0.02 * r), Color("#f7f4ec"), 0.14 * r, -0.21 * r, 0.09 * r, {"spec": false, "lw": LW * 0.6})
	c.fill_rect(0.06 * r, -0.27 * r, 0.17 * r, 0.04 * r, Color("#e0443e"))
	c.text("PRESS", 0.145 * r, -0.165 * r, 0.06 * r, INK)
	if lv == 3:
		line(c, 0.02 * r, GOLD, func(): c.move(-0.12 * r, -0.6 * r); c.quad(0.0, -0.4 * r, 0.12 * r, -0.6 * r))
	head_push(c, r, P)
	var hx := 0.06 * r
	var hy := -0.86 * r
	head(c, r, hx, hy, 0.23 * r, 0.25 * r, skin)
	for ab in [[0.08, 0.14], [0.16, 0.17], [0.0, 0.16], [0.12, 0.2], [0.04, 0.2]]:
		dot(c, hx + ab[0] * r, hy + ab[1] * r, 0.013 * r, Color(0.35, 0.25, 0.2, 0.55))
	if lv == 1:
		form(c, func():
			c.begin(); c.move(hx - 0.24 * r, hy - 0.0)
			for k in 7:
				var a := PI * 1.05 + k * 0.2
				c.line_to(hx + cos(a) * (0.27 if k % 2 == 0 else 0.2) * r, hy - 0.04 * r + sin(a) * (0.27 if k % 2 == 0 else 0.2) * r)
			c.line_to(hx + 0.2 * r, hy - 0.12 * r); c.quad(hx, hy - 0.1 * r, hx - 0.24 * r, hy - 0.0); c.close(), Color("#3a2416"), hx, hy - 0.18 * r, 0.25 * r, {"spec": false})
	else:
		var hatc := Color("#1d1d28") if lv == 3 else Color("#6b5a45")
		form(c, func(): c.begin(); c.oval_path(hx, hy - 0.15 * r, 0.38 * r, 0.07 * r), hatc, hx, hy - 0.15 * r, 0.36 * r, {"spec": false})
		var cr := func(): c.begin(); c.move(hx - 0.22 * r, hy - 0.15 * r); c.quad(hx - 0.24 * r, hy - 0.42 * r, hx, hy - 0.4 * r); c.quad(hx + 0.24 * r, hy - 0.42 * r, hx + 0.22 * r, hy - 0.15 * r); c.close()
		form(c, cr, hatc, hx, hy - 0.28 * r, 0.24 * r)
		c.save(); cr.call(); c.clip()
		c.fill_rect(hx - 0.3 * r, hy - 0.22 * r, 0.6 * r, 0.06 * r, GOLD if lv == 3 else Color("#2a2a30"))
		c.restore()
		form(c, func(): c.begin(); c.round_rect(hx + 0.04 * r, hy - 0.3 * r, 0.12 * r, 0.09 * r, 0.01 * r), Color("#f7f4ec"), hx + 0.1 * r, hy - 0.25 * r, 0.06 * r, {"spec": false, "lw": LW * 0.5})
	if aim < 0.5:
		if lv == 3 and P.hurt <= 0.35:
			form(c, func(): c.begin(); c.round_rect(hx + 0.04 * r, hy - 0.06 * r, 0.24 * r, 0.09 * r, 0.04 * r), Color("#111111"), hx + 0.16 * r, hy - 0.02 * r, 0.12 * r, {"spec": false, "lw": LW * 0.8})
		else:
			eyes(c, [[hx + 0.14 * r, hy - 0.01 * r]], 0.05 * r, P)
			brow(c, hx + 0.14 * r, hy - 0.09 * r, 0.16 * r, -0.6)
	line(c, 0.018 * r, INK, func(): c.move(hx + 0.08 * r, hy + 0.13 * r); c.quad(hx + 0.16 * r, hy + 0.17 * r, hx + 0.23 * r, hy + 0.1 * r))
	c.restore()
	# camera: at the chest between shots, up at the eye to shoot
	var k := eio(minf(1.0, aim))
	var cx := lerpf(0.34 * r, 0.24 * r, k)
	var cy := lerpf(-0.34 * r, -0.84 * r, k)
	limb(c, r, -0.12 * r, -0.5 * r, cx + 0.22 * r, cy + 0.09 * r, 0.14 * r, sh(shirt, -0.2), skin, 0.2)
	line(c, 0.016 * r, Color("#2a2a30"), func(): c.move(cx - 0.12 * r, cy - 0.04 * r); c.quad(-0.1 * r, -0.4 * r, -0.02 * r, -0.62 * r))
	var L := (0.36 if lv == 3 else (0.24 if lv == 2 else 0.18)) * r
	form(c, func(): c.begin(); c.round_rect(cx + 0.12 * r, cy - 0.08 * r, L, 0.16 * r, 0.03 * r), Color("#2a2a30") if lv < 3 else Color("#f2efe6"), cx + 0.12 * r + L * 0.5, cy, 0.12 * r, {"spec": false, "lw": LW * 0.85})
	if lv == 3: c.fill_rect(cx + 0.12 * r + L * 0.7, cy - 0.08 * r, 0.03 * r, 0.16 * r, Color("#e0443e"))
	form(c, func(): c.begin(); c.round_rect(cx - 0.15 * r, cy - 0.1 * r, 0.3 * r, 0.2 * r, 0.04 * r), cam, cx, cy, 0.16 * r, {"lw": LW * 0.9})
	oval(c, cx + 0.13 * r + L, cy, 0.03 * r, 0.075 * r, Color("#5a8ab8"), 0.0, {"spec": false, "lw": LW * 0.7})
	form(c, func(): c.begin(); c.round_rect(cx - 0.08 * r, cy - 0.27 * r, 0.16 * r, 0.17 * r, 0.03 * r), Color("#1d1d22"), cx, cy - 0.18 * r, 0.09 * r, {"spec": false, "lw": LW * 0.8})
	c.fill_rect(cx + 0.04 * r, cy - 0.25 * r, 0.03 * r, 0.12 * r, Color("#f4f8ff"))
	c.fill_rect(cx - 0.1 * r, cy - 0.06 * r, 0.07 * r, 0.04 * r, Color("#e0443e") if lv < 3 else Color("#2a2a30"))
	limb(c, r, 0.12 * r, -0.48 * r, cx - 0.1 * r, cy + 0.07 * r, 0.14 * r, shirt, skin, -0.2)
	c.restore()

# ---------------- Электрик / Lineman (chain lightning) ----------------
static func _clamp(c: Cv, r: float, x: float, y: float, a: float, col: Color, open: float) -> void:
	c.save(); c.translate(x, y); c.rotate(a)
	for s in [-1.0, 1.0]:
		c.begin(); c.move(0.0, s * 0.02 * r); c.line_to(0.22 * r, s * (0.015 + open * 0.07) * r); c.line_to(0.2 * r, s * (0.045 + open * 0.07) * r); c.line_to(0.0, s * 0.06 * r); c.close()
		c.fill(Color("#c3cbd6")); c.stroke(INK, LW * 0.6)
	form(c, func(): c.begin(); c.round_rect(-0.2 * r, -0.05 * r, 0.21 * r, 0.1 * r, 0.04 * r), col, -0.1 * r, 0, 0.1 * r, {"spec": false, "lw": LW * 0.8})
	c.restore()

## Электрик clamps: x = spread (charging), y = snap (fired). In idle he taps
## them together for a test spark at u 0.5 and they jump apart.
static func lineman_k(P: Dictionary) -> Vector2:
	var act: float = P.act
	if P.anim == "idle":
		var u := idle_u(P)
		var tap := env(u, 0.36, 0.5, 0.5, 0.56)
		var jump := env(u, 0.5, 0.56, 0.6, 0.72)
		var rest := 0.12 + 0.05 * sin(u * TAU * 2.0)
		return Vector2(rest * (1.0 - tap) + jump * 0.4, tap * 0.8)
	return Vector2(-act if act < 0 else 0.0, act if act > 0 else 0.0)

static func lineman_spark(P: Dictionary) -> float:
	return env(idle_u(P), 0.47, 0.5, 0.52, 0.6) if P.anim == "idle" else 0.0

static func d_lineman(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var hat := Color("#f2f4f7") if lv == 3 else (Color("#ff8a1f") if lv == 2 else Color("#ffd23a"))
	var vest := Color("#c6ff2e") if lv == 3 else Color("#ff7a1a")
	var shirt := Color("#2b3a5a")
	var glove := Color("#c9a04a")
	var skin := Color("#d69b73")
	var t: float = P.t
	var kk := lineman_k(P)
	var spread: float = kk.x
	var snap: float = kk.y
	var spk := lineman_spark(P)
	# heavy boots: short steps, low lift
	legs(c, r, P, shirt, Color("#3a2418"), 0.16, 0.05, 0.09)
	torso_push(c, r, P)
	if lv == 2:
		form(c, func(): c.begin(); c.round_rect(-0.64 * r, -0.44 * r, 0.34 * r, 0.42 * r, 0.04 * r), Color("#2a2a30"), -0.47 * r, -0.23 * r, 0.26 * r, {"spec": false})
		c.fill_rect(-0.64 * r, -0.3 * r, 0.34 * r, 0.08 * r, Color("#ffd23a"))
		for tk in [[-0.58, Color("#e0443e")], [-0.42, Color("#2a2a30")]]:
			form(c, func(): c.begin(); c.round_rect(tk[0] * r, -0.5 * r, 0.07 * r, 0.07 * r, 0.015 * r), tk[1], tk[0] * r + 0.035 * r, -0.47 * r, 0.04 * r, {"spec": false, "lw": LW * 0.6})
	elif lv == 3:
		form(c, func(): c.begin(); c.round_rect(-0.68 * r, -0.24 * r, 0.36 * r, 0.24 * r, 0.04 * r), Color("#5a606b"), -0.5 * r, -0.12 * r, 0.2 * r, {"spec": false})
		var coil := func(): c.begin(); c.round_rect(-0.6 * r, -0.96 * r, 0.2 * r, 0.74 * r, 0.06 * r)
		form(c, coil, Color("#c87533"), -0.5 * r, -0.6 * r, 0.3 * r)
		c.save(); coil.call(); c.clip()
		for k in 9: c.fill_rect(-0.62 * r, -0.92 * r + k * 0.08 * r, 0.24 * r, 0.025 * r, Color("#8a4a1e"))
		c.restore()
		c.glow(-0.5 * r, -1.04 * r, 0.32 * r, Color("#9ff6ff"), 0.45 + 0.25 * sin(t * 2.0 * PI))
		form(c, E(c, -0.5 * r, -1.02 * r, 0.2 * r, 0.08 * r), Color("#d7dde6"), -0.5 * r, -1.02 * r, 0.2 * r, {"lw": LW * 0.8})
	var tor := func(): c.begin(); c.move(-0.3 * r, -0.6 * r); c.line_to(0.3 * r, -0.6 * r); c.line_to(0.34 * r, 0.3 * r); c.line_to(-0.34 * r, 0.3 * r); c.close()
	form(c, tor, shirt, 0, -0.15 * r, 0.55 * r)
	c.save(); tor.call(); c.clip()
	c.fill_rect(-0.36 * r, -0.5 * r, 0.6 * r, 0.7 * r, vest)
	c.fill_rect(-0.36 * r, -0.5 * r, 0.6 * r, 0.04 * r, sh(vest, -0.2))
	for yy in [-0.22, 0.02]:
		c.fill_rect(-0.36 * r, yy * r, 0.6 * r, 0.06 * r, Color("#e6eef2"))
		c.fill_rect(-0.36 * r, yy * r + 0.025 * r, 0.6 * r, 0.012 * r, Color("#aab4be"))
	c.fill_rect(-0.4 * r, 0.17 * r, 0.8 * r, 0.09 * r, Color("#6b4a2a"))
	c.restore()
	form(c, func(): c.begin(); c.round_rect(-0.3 * r, 0.12 * r, 0.16 * r, 0.18 * r, 0.03 * r), Color("#7a5232"), -0.22 * r, 0.21 * r, 0.1 * r, {"spec": false, "lw": LW * 0.7})
	head_push(c, r, P)
	var hx := 0.06 * r
	var hy := -0.86 * r
	head(c, r, hx, hy, 0.23 * r, 0.25 * r, skin)
	for ab in [[0.1, 0.15], [0.18, 0.16], [0.02, 0.17], [0.14, 0.2]]:
		dot(c, hx + ab[0] * r, hy + ab[1] * r, 0.013 * r, Color(0.3, 0.2, 0.15, 0.5))
	eyes(c, [[hx + 0.14 * r, hy - 0.0 * r]], 0.05 * r, P)
	brow(c, hx + 0.14 * r, hy - 0.08 * r, 0.16 * r, 0.9 if P.act != 0 else 0.0)
	line(c, 0.018 * r, INK, func(): c.move(hx + 0.1 * r, hy + 0.13 * r); c.line_to(hx + 0.22 * r, hy + 0.12 * r))
	# hard hat
	form(c, func(): c.begin(); c.oval_path(hx + 0.04 * r, hy - 0.12 * r, 0.34 * r, 0.06 * r), sh(hat, -0.08), hx + 0.04 * r, hy - 0.12 * r, 0.32 * r, {"spec": false})
	var dome := func(): c.begin(); c.ellipse(hx, hy - 0.13 * r, 0.25 * r, 0.24 * r, 0, PI, TAU); c.close()
	form(c, dome, hat, hx, hy - 0.22 * r, 0.25 * r)
	c.save(); dome.call(); c.clip(); c.fill_rect(hx - 0.03 * r, hy - 0.4 * r, 0.06 * r, 0.3 * r, sh(hat, -0.15)); c.restore()
	if lv == 3:
		form(c, func(): c.begin(); c.round_rect(hx + 0.17 * r, hy - 0.27 * r, 0.1 * r, 0.1 * r, 0.03 * r), Color("#2a2a30"), hx + 0.22 * r, hy - 0.22 * r, 0.06 * r, {"spec": false, "lw": LW * 0.7})
		c.glow(hx + 0.3 * r, hy - 0.22 * r, 0.22 * r, Color(1, 0.97, 0.75), 0.7)
		dot(c, hx + 0.26 * r, hy - 0.22 * r, 0.035 * r, Color("#fffbe0"))
	c.restore()
	# jumper clamps: spread to charge, snapped together to fire
	# the clamps bob with each heavy step; the cables sway
	var sw: float = sin(P.w * TAU) * 0.04 * r if P.w != null else 0.0
	var nx := 0.44 * r - spread * 0.26 * r + snap * 0.12 * r
	var ny := -0.3 * r - spread * 0.44 * r - snap * 0.08 * r + sw
	var fx2 := 0.3 * r + spread * 0.04 * r + snap * 0.28 * r
	var fy2 := -0.2 * r + spread * 0.2 * r - snap * 0.16 * r - sw
	var anchor := Vector2(-0.4 * r, -0.12 * r) if lv >= 2 else Vector2(-0.28 * r, 0.18 * r)
	line(c, 0.035 * r, Color("#1d1d22"), func(): c.move(fx2 - 0.1 * r, fy2 + 0.04 * r); c.quad(-sw * 1.5, 0.42 * r, anchor.x, anchor.y))
	limb(c, r, -0.12 * r, -0.5 * r, fx2 - 0.12 * r, fy2 + 0.02 * r, 0.14 * r, sh(shirt, -0.2), glove, 0.18)
	var af := -0.25 - snap * 0.3
	_clamp(c, r, fx2, fy2, af, Color("#2a2a30"), spread)
	line(c, 0.035 * r, Color("#c8322b"), func(): c.move(nx - 0.1 * r, ny + 0.04 * r); c.quad(0.12 * r + sw * 1.5, 0.48 * r, anchor.x + 0.04 * r, anchor.y + 0.04 * r))
	limb(c, r, 0.12 * r, -0.48 * r, nx - 0.12 * r, ny + 0.02 * r, 0.14 * r, shirt, glove, -0.18)
	var an := 0.2 + snap * 0.35 - spread * 0.4
	_clamp(c, r, nx, ny, an, Color("#e0443e"), spread)
	if spk > 0.0:
		# test spark where the jaws touch; a few sparks fly off as they part
		var n0 := Vector2(nx, ny) + Vector2(cos(an), sin(an)) * 0.21 * r
		var f0 := Vector2(fx2, fy2) + Vector2(cos(af), sin(af)) * 0.21 * r
		var m := (n0 + f0) * 0.5
		c.glow(m.x, m.y, 0.45 * r * spk, Color(0.6, 0.95, 1.0), 0.9 * spk)
		if spk > 0.7:
			zig(c, n0.x, n0.y, f0.x, f0.y, 3, 0.1 * r, Color("#e6fdff"), maxf(1.2, 0.045 * r))
			star(c, m.x, m.y, 0.17 * r, 4, Color("#fffbe0"), true)
		for i in 5:
			var a := -2.2 + i * 0.75
			var d := (0.14 + 0.24 * (1.0 - spk)) * r
			dot(c, m.x + cos(a) * d, m.y + sin(a) * d + (1.0 - spk) * 0.12 * r, 0.035 * r, Color("#fff3b0") if i % 2 == 0 else Color("#bff6ff"))
	c.restore()

# ---------------- Дед-пиротехник / Fireworks Gramps ----------------
static func pyro_ang(P: Dictionary) -> float:
	var G: float = -0.55 + P.arm * 0.4
	var p = P.ap
	if p == null:
		return G
	if p < 0.42: return lerpf(G, 1.9, eio(p / 0.42))
	if p < 0.54: return lerpf(1.9, -2.1, eo((p - 0.42) / 0.12))
	if p < 0.7: return -2.1
	return lerpf(-2.1, G, eio((p - 0.7) / 0.3))

static func d_pyro(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var shirt := Color("#1d1d28") if lv == 3 else (Color("#d8452f") if lv == 2 else Color("#2fb5a8"))
	var flower := GOLD if lv == 3 else (Color("#ffd23a") if lv == 2 else Color("#f7f4ec"))
	var hatc := Color("#1d1d28") if lv == 3 else (Color("#c8322b") if lv == 2 else Color("#c9b48a"))
	var skin := Color("#efc6a6")
	var t: float = P.t
	# skinny legs, socks and sandals
	for sp in [[-1.0, 0.0], [1.0, PI]]:
		var s: float = sp[0]
		var ph: float = sp[1]
		var lift := foot(P, ph) * 0.12 * r
		var lx := s * 0.15 * r + (sin(P.w * TAU + ph) * 0.06 * r if P.w != null else 0.0)
		var col := sh(skin, -0.15) if s < 0 else skin
		line(c, 0.09 * r, col, func(): c.move(lx, 0.36 * r); c.line_to(lx, 0.84 * r - lift))
		form(c, func(): c.begin(); c.round_rect(lx - 0.07 * r, 0.66 * r - lift, 0.14 * r, 0.2 * r, 0.03 * r), Color("#f4f4f4") if s > 0 else Color("#d9d9d9"), lx, 0.76 * r - lift, 0.1 * r, {"spec": false, "lw": LW * 0.7})
		form(c, func(): c.begin(); c.round_rect(lx - 0.1 * r, 0.86 * r - lift, 0.3 * r, 0.1 * r, 0.04 * r), Color("#7a4a2a") if s > 0 else Color("#5e3a22"), lx + 0.05 * r, 0.91 * r - lift, 0.12 * r, {"spec": false, "lw": LW * 0.7})
	torso_push(c, r, P)
	# an old man's stoop
	c.translate(0, 0.32 * r); c.rotate(0.1); c.translate(0, -0.32 * r)
	# fireworks on the back
	if lv < 3:
		var cw := (0.4 if lv == 2 else 0.34) * r
		var ch := (0.5 if lv == 2 else 0.44) * r
		var cx0 := -0.24 * r - cw
		var cy0 := -0.5 * r
		var n := 4 if lv == 2 else 3
		var cols := [Color("#e0443e"), Color("#3aa8ff"), Color("#38e05a"), Color("#ffd23a")]
		for k in n:
			var rx := cx0 + (k + 0.6) * cw / (n + 0.2)
			var top := cy0 - (0.32 + (k % 2) * 0.12) * r
			line(c, 0.025 * r, Color("#8a5a32"), func(): c.move(rx, cy0 + 0.1 * r); c.line_to(rx, top))
			form(c, func(): c.begin(); c.move(rx - 0.04 * r, top + 0.14 * r); c.line_to(rx, top - 0.04 * r); c.line_to(rx + 0.04 * r, top + 0.14 * r); c.close(), cols[k], rx, top + 0.06 * r, 0.06 * r, {"spec": false, "lw": LW * 0.6})
		var crate := func(): c.begin(); c.rect(cx0, cy0, cw, ch)
		form(c, crate, Color("#b07a44"), cx0 + cw * 0.5, cy0 + ch * 0.5, 0.3 * r, {"spec": false})
		c.save(); crate.call(); c.clip()
		for k in 3: c.fill_rect(cx0, cy0 + (k + 1) * ch / 4.0, cw, 0.02 * r, Color("#7a4a22"))
		c.restore()
		c.text("!", cx0 + cw * 0.5, cy0 + ch * 0.62, 0.22 * r, Color("#e0443e"))
	else:
		for k in 6:
			var tx := -0.66 * r + (k % 3) * 0.14 * r
			var ty := -0.62 * r + (k / 3) * 0.2 * r
			form(c, func(): c.begin(); c.round_rect(tx, ty, 0.13 * r, 0.5 * r, 0.03 * r), Color("#c8322b") if k % 2 == 0 else Color("#f2c14e"), tx + 0.065 * r, ty + 0.25 * r, 0.12 * r, {"spec": false, "lw": LW * 0.7})
			dot(c, tx + 0.065 * r, ty + 0.03 * r, 0.035 * r, Color("#2a2a30"))
		c.glow(-0.52 * r, -0.66 * r, 0.25 * r, Color(1, 0.6, 0.2), 0.4 + 0.3 * sin(t * 3.0 * PI))
	# cane in the far hand
	var cnx: float = 0.02 * r + P.arm * 0.03 * r
	line(c, 0.05 * r, Color("#7a4a22") if lv < 3 else Color("#2a2a30"), func(): c.move(cnx, -0.06 * r); c.line_to(cnx + 0.1 * r, 0.62 * r))
	limb(c, r, -0.14 * r, -0.48 * r, cnx, -0.06 * r, 0.14 * r, sh(shirt, -0.25), skin, 0.2)
	if lv == 3: dot(c, cnx, -0.1 * r, 0.05 * r, GOLD)
	# hawaiian shirt
	var tor := func(): c.begin(); c.move(-0.3 * r, -0.58 * r); c.line_to(0.28 * r, -0.58 * r); c.line_to(0.36 * r, 0.36 * r); c.line_to(-0.36 * r, 0.36 * r); c.close()
	form(c, tor, shirt, 0, -0.12 * r, 0.55 * r)
	c.save(); tor.call(); c.clip()
	for fl in [[-0.18, -0.35], [0.12, -0.2], [-0.1, 0.08], [0.2, 0.2], [-0.28, 0.25], [0.02, -0.48]]:
		var fx: float = fl[0] * r
		var fy: float = fl[1] * r
		for k in 5:
			var a := k * TAU / 5.0
			dot(c, fx + cos(a) * 0.045 * r, fy + sin(a) * 0.045 * r, 0.035 * r, flower)
		dot(c, fx, fy, 0.025 * r, Color("#ff8a1f") if lv < 3 else Color("#f7f4ec"))
	c.fill_rect(0.1 * r, -0.58 * r, 0.025 * r, 0.96 * r, sh(shirt, -0.3))
	c.restore()
	head_push(c, r, P)
	var hx := 0.08 * r
	var hy := -0.84 * r
	head(c, r, hx, hy, 0.23 * r, 0.24 * r, skin)
	# long white beard
	form(c, func(): c.begin(); c.move(hx - 0.1 * r, hy + 0.02 * r); c.quad(hx + 0.1 * r, hy + 0.14 * r, hx + 0.27 * r, hy + 0.04 * r); c.quad(hx + 0.28 * r, hy + 0.36 * r, hx + 0.12 * r, hy + 0.56 * r); c.quad(hx - 0.06 * r, hy + 0.36 * r, hx - 0.1 * r, hy + 0.02 * r); c.close(), Color("#f4f4f4"), hx + 0.1 * r, hy + 0.25 * r, 0.25 * r, {"spec": false})
	line(c, 0.012 * r, Color("#c9cdd3"), func(): c.move(hx + 0.08 * r, hy + 0.2 * r); c.line_to(hx + 0.1 * r, hy + 0.42 * r))
	oval(c, hx + 0.25 * r, hy + 0.03 * r, 0.06 * r, 0.05 * r, Color("#e88a7a"), 0.0, {"spec": false, "lw": LW * 0.7})
	if P.hurt > 0.35:
		eyes(c, [[hx + 0.14 * r, hy - 0.03 * r]], 0.045 * r, P)
	else:
		dot(c, hx + 0.15 * r, hy - 0.03 * r, 0.025 * r, INK)
	c.begin(); c.circle(hx + 0.14 * r, hy - 0.03 * r, 0.065 * r); c.stroke(INK, LW * 0.7)
	line(c, 0.04 * r, Color("#f4f4f4"), func(): c.move(hx + 0.06 * r, hy - 0.12 * r); c.line_to(hx + 0.22 * r, hy - 0.14 * r))
	# bucket hat
	var brim := func(): c.begin(); c.move(hx - 0.3 * r, hy - 0.08 * r); c.quad(hx, hy - 0.2 * r, hx + 0.32 * r, hy - 0.08 * r); c.line_to(hx + 0.26 * r, hy - 0.16 * r); c.quad(hx, hy - 0.26 * r, hx - 0.24 * r, hy - 0.16 * r); c.close()
	form(c, func(): c.begin(); c.move(hx - 0.2 * r, hy - 0.14 * r); c.quad(hx - 0.2 * r, hy - 0.4 * r, hx, hy - 0.4 * r); c.quad(hx + 0.2 * r, hy - 0.4 * r, hx + 0.2 * r, hy - 0.14 * r); c.close(), hatc, hx, hy - 0.28 * r, 0.22 * r)
	form(c, brim, sh(hatc, -0.08), hx, hy - 0.14 * r, 0.3 * r, {"spec": false})
	if lv == 3: c.fill_rect(hx - 0.2 * r, hy - 0.2 * r, 0.4 * r, 0.04 * r, GOLD)
	c.restore()
	# throwing arm with a lit firecracker
	var ka := pyro_ang(P)
	c.save(); c.translate(0.12 * r, -0.46 * r); c.rotate(ka)
	sleeve(c, r, 0.38 * r, 0.16 * r, shirt, skin)
	var hold: bool = P.ap == null or P.ap < 0.5 or P.ap > 0.8
	if hold:
		c.save(); c.translate(0.0, 0.44 * r); c.rotate(1.3)
		form(c, func(): c.begin(); c.round_rect(-0.05 * r, -0.16 * r, 0.1 * r, 0.3 * r, 0.03 * r), Color("#e0443e") if lv < 3 else GOLD, 0, 0, 0.12 * r, {"spec": false, "lw": LW * 0.7})
		line(c, 0.012 * r, Color("#2a2a30"), func(): c.move(0, -0.16 * r); c.quad(0.04 * r, -0.22 * r, 0.02 * r, -0.27 * r))
		var fl := 0.6 + 0.4 * absf(sin(t * 10.0 * PI))
		c.glow(0.02 * r, -0.28 * r, 0.16 * r, Color(1, 0.75, 0.3), fl)
		star(c, 0.02 * r, -0.28 * r, 0.06 * r * fl + 0.02 * r, 6, Color("#fff3b0"), true)
		c.restore()
	c.restore()
	c.restore()

# ---------------- Дрон (summoned by the hacker) ----------------
static func d_drone(c: Cv, r: float, P: Dictionary) -> void:
	var lv: int = P.lv
	var body := Color("#1b1d24") if lv == 3 else (Color("#2f6b45") if lv == 2 else Color("#5a606b"))
	var led := Color("#33f0ff") if lv == 3 else (Color("#5dff7a") if lv == 2 else Color("#ff4747"))
	var t: float = P.t
	var y0 := -0.2 * r
	for k in 2:
		var s := -1.0 if k == 0 else 1.0
		var ax := s * 0.62 * r
		var ay := y0 - 0.18 * r
		line(c, 0.08 * r, sh(body, -0.25) if k == 0 else body, func(): c.move(0, y0); c.line_to(ax, ay))
		form(c, func(): c.begin(); c.round_rect(ax - 0.07 * r, ay - 0.08 * r, 0.14 * r, 0.13 * r, 0.03 * r), Color("#3a3d46"), ax, ay, 0.07 * r, {"spec": false, "lw": LW * 0.7})
		c.begin(); c.oval_path(ax, ay - 0.12 * r, 0.36 * r, 0.06 * r); c.fill(Color(1, 1, 1, 0.38)); c.stroke(Color(INK, 0.5), LW * 0.5)
		var bl := cos(t * 30.0 * PI + k * 1.3) * 0.34 * r
		line(c, 0.025 * r, Color("#2a2a30"), func(): c.move(ax - bl, ay - 0.12 * r); c.line_to(ax + bl, ay - 0.12 * r))
	var bd := E(c, 0, y0, 0.36 * r, 0.17 * r)
	form(c, bd, body, 0, y0, 0.36 * r)
	c.save(); bd.call(); c.clip(); c.fill_rect(-0.4 * r, y0 - 0.03 * r, 0.8 * r, 0.05 * r, led if lv == 3 else sh(body, 0.3)); c.restore()
	form(c, E(c, 0.3 * r, y0 + 0.06 * r, 0.11 * r, 0.1 * r), Color("#26272e"), 0.3 * r, y0 + 0.06 * r, 0.1 * r, {"spec": false, "lw": LW * 0.8})
	c.glow(0.35 * r, y0 + 0.06 * r, 0.18 * r, led, 0.6 + 0.4 * absf(P.act))
	dot(c, 0.35 * r, y0 + 0.06 * r, 0.045 * r, led)
	line(c, 0.03 * r, Color("#2a2a30"), func(): c.move(-0.16 * r, y0 + 0.14 * r); c.line_to(-0.2 * r, y0 + 0.27 * r); c.move(0.12 * r, y0 + 0.14 * r); c.line_to(0.16 * r, y0 + 0.27 * r))

# ---------------- per-character overlays (body space, drawn after the critter) ----------------
static func x_overlay(id: String, c: Cv, r: float, P: Dictionary) -> void:
	var t: float = P.t
	match id:
		"golem":
			if P.act < 0:
				var k: float = -P.act
				for i in 2:
					zig(c, 0.5 * r, -0.2 * r + i * 0.3 * r, 0.5 * r + (0.3 + randf() * 0.25) * r, -0.35 * r + i * 0.4 * r, 4, 0.15 * r, Color("#9ff6ff"), maxf(1.2, 0.04 * r * k))
				c.glow(0.6 * r, 0, 0.4 * r * k, rgba(140, 230, 255, 0.9), 0.6 * k)
			if P.hurt > 0:
				for i in 3:
					var a := randf() * TAU
					zig(c, cos(a) * 0.3 * r, -0.4 * r + sin(a) * 0.4 * r, cos(a) * 0.75 * r, -0.4 * r + sin(a) * 0.8 * r, 3, 0.2 * r, Color("#bff6ff"), maxf(1.0, 0.035 * r))
		"owl":
			if P.act > 0:
				var k: float = 1.0 - P.act
				for i in 3:
					puff(c, 1.45 * r + k * 0.3 * r + i * 0.12 * r, -0.46 * r - k * 0.6 * r - i * 0.1 * r, (0.07 + k * 0.12) * r, (1.0 - k) * 0.7, Color("#ddd6cc"))
				var sx := 0.1 * r - k * 0.5 * r
				var sy := -0.55 * r - sin(k * PI) * 0.5 * r + k * k * 0.6 * r
				c.save(); c.translate(sx, sy); c.rotate(k * 12.0)
				c.fill_rect(-0.04 * r, -0.015 * r, 0.08 * r, 0.03 * r, GOLD); c.stroke_rect(-0.04 * r, -0.015 * r, 0.08 * r, 0.03 * r, INK, 1.0)
				c.restore()
			if P.act < 0 and P.act > -0.5:
				star(c, 0.15 * r, -0.5 * r, 0.08 * r, 4, Color("#fff6b0"), true)
		"frog":
			var lv: int = P.lv
			var neon := Color8(255, 61, 242) if lv == 3 else (Color8(51, 240, 255) if lv == 2 else Color8(155, 232, 255))
			if P.w != null:
				for i in 3:
					var y := (0.85 - i * 0.35) * r
					var l := (0.6 + fmod(t * 3.0 + i * 0.37, 1.0) * 0.6) * r
					c.begin(); c.move(-0.3 * r, y); c.line_to(-0.3 * r - l, y)
					c.lin_grad(-0.3 * r, 0, -0.3 * r - l, 0, Color(neon, 0.8), Color(neon, 0.0))
					c.stroke(Color.WHITE, maxf(1.5, 0.06 * r))
					c.no_grad()
			if P.act < 0 and (P.ap == null or P.ap < 0.42):
				var k: float = -P.act
				for i in 4:
					dot(c, 0.3 * r + randf() * 0.4 * r, 0.95 * r - randf() * 0.25 * r, 0.03 * r, Color(1, 0.82, 0.23, k) if i % 2 == 1 else Color(1, 1, 1, k))
				puff(c, -0.2 * r, 0.9 * r, 0.12 * r * k, 0.5 * k, Color("#e8c9a6"))
			if P.ap != null and P.ap > 0.42 and P.ap < 0.72:
				var a := ronin_ang(P)
				var a0 := minf(1.05, a + 1.8)
				var th := func(x: float) -> float: return atan2(cos(x), -sin(x))
				var k: float = 1.0 if P.ap < 0.54 else 1.0 - (P.ap - 0.54) / 0.18
				var R := 1.35 * r
				c.save(); c.translate(0.18 * r, -0.45 * r); c.alpha = k
				for wc in [[0.2, Color(neon, 0.35)], [0.1, Color(neon, 1.0)], [0.035, Color.WHITE]]:
					c.begin(); c.arc(0, 0, R, th.call(a0), th.call(a), true); c.stroke(wc[1], wc[0] * r * k)
				c.restore()
		"tort":
			if P.act == 0 and P.w == null:
				var ph := fmod(t * 0.7, 1.0)
				var al := sin(ph * PI) * 0.8
				_note(c, 0.4 * r + ph * 0.3 * r, -1.25 * r - ph * 0.4 * r, 0.3 * r, Color(1, 1, 1, al), ph >= 0.5)
			if P.act > 0:
				for i in 3:
					c.begin(); c.arc(-0.55 * r, -0.3 * r, (0.35 + i * 0.15 + (1.0 - P.act) * 0.3) * r, 2.4, 3.9); c.stroke(Color(1, 1, 1, P.act * 0.7), 0.03 * r)
		"witch":
			var cols := [Color("#d98b3a"), Color("#ff9ad9"), Color("#5ff0e0"), Color("#ffd23a")]
			for i in 4:
				var a := t * 0.9 + i / 4.0 * TAU
				c.begin(); c.circle(cos(a) * 0.6 * r, -0.35 * r + sin(a) * 0.16 * r, 0.045 * r); c.fill(cols[i]); c.stroke(INK, 1.0)
			if P.act < 0:
				var k: float = -P.act
				var pu := 0.5 + 0.5 * sin(t * 18.0)
				c.begin(); c.circle(0.62 * r, -0.42 * r - 0.25 * r * k, (0.25 + pu * 0.15) * r); c.stroke(Color(1, 1, 1, k * 0.8), 0.04 * r)
		"bees":
			if P.hurt > 0 and P.hurt < 1:
				var k: float = 1.0 - P.hurt
				c.save(); c.translate(0.05 * r - k * 0.7 * r, -0.95 * r - k * 0.35 * r + k * k * 1.6 * r); c.rotate(k * 9.0)
				form(c, func(): c.begin(); c.round_rect(-0.07 * r, -0.05 * r, 0.14 * r, 0.1 * r, 0.03 * r), Color("#a8c98a"), 0, 0, 0.08 * r, {"spec": false, "lw": LW * 0.7})
				c.restore()
		"cactus":
			if P.act > 0:
				var k: float = 1.0 - P.act
				puff(c, 1.0 * r + k * 0.3 * r, 0.05 * r - k * 0.3 * r, (0.1 + k * 0.12) * r, (1.0 - k) * 0.8)
				puff(c, -0.3 * r, -1.0 * r - k * 0.4 * r, (0.06 + k * 0.1) * r, (1.0 - k) * 0.6)
			if P.act == 0 and fmod(t, 3.0) < 0.2:
				for i in 3:
					c.begin(); c.move(-0.45 * r, -0.92 * r + i * 0.08 * r); c.line_to(0.45 * r, -0.92 * r + i * 0.08 * r); c.stroke(Color(0.49, 1.0, 0.94, 0.8), 1.5)
		"moth":
			var mx := 0.9 * r
			var my := -0.28 * r
			var g := Color("#b6ff3a") if P.lv == 3 else Color("#7dff6a")
			if P.act < 0:
				var k: float = -P.act
				for i in 4:
					var b := fmod(t * 2.0 + i / 4.0, 1.0)
					c.save(); c.alpha = k * (1.0 - b)
					c.begin(); c.circle(mx + sin(i * 3.0 + t * 6.0) * 0.05 * r, my - b * 0.35 * r, (0.025 + 0.02 * (i % 2)) * r); c.fill(g); c.stroke(INK, 1.0)
					c.restore()
			if P.act > 0:
				var k: float = 1.0 - P.act
				for i in 6:
					var a := -0.6 + i * 0.24
					var v := (0.5 + (i % 3) * 0.25) * r
					c.begin(); c.oval_path(mx + cos(a) * v * k * 2.0, my + sin(a) * v * k * 2.0 + k * k * 0.8 * r, 0.04 * r, 0.03 * r, a); c.fill(Color(g, 1.0 - k))
		"courier":
			if P.w != null:
				for i in 3:
					var y := (-0.55 + i * 0.38) * r
					var l := (0.35 + fmod(P.w + i * 0.37, 1.0) * 0.5) * r
					c.begin(); c.move(-0.9 * r, y); c.line_to(-0.9 * r - l, y)
					c.stroke(Color(1, 1, 1, 0.6), maxf(1.2, 0.045 * r))
		"biker":
			c.save(); c.translate(-0.8 * r, r); c.rotate(-biker_wheelie(P)); c.translate(0.8 * r, -r)
			var sp := 2.0 if P.w != null else 1.0
			for i in 2:
				var ph := fmod(t * sp + i * 0.5, 1.0)
				puff(c, -1.32 * r - ph * 0.45 * r, 0.58 * r - ph * 0.3 * r, (0.05 + ph * 0.11) * r, (1.0 - ph) * 0.5, Color("#cfcac2"))
			if P.lv == 3 and (P.w != null or P.act < 0):
				var fl := 0.65 + 0.35 * absf(sin(t * 4.0 * TAU))
				c.glow(-1.34 * r, 0.6 * r, 0.3 * r, Color(1, 0.55, 0.15), fl)
				c.begin(); c.move(-1.24 * r, 0.54 * r); c.quad(-1.4 * r, 0.5 * r, -1.36 * r - 0.3 * r * fl, 0.6 * r); c.quad(-1.4 * r, 0.7 * r, -1.24 * r, 0.66 * r); c.close()
				c.fill(Color("#ffb03a")); c.stroke(INK, LW * 0.6)
				star(c, -1.36 * r, 0.6 * r, 0.07 * r * fl, 5, Color("#fff3b0"), true)
			c.restore()
		"lineman":
			torso_push(c, r, P)
			if P.lv == 3 and fmod(t, 0.5) < 0.3:
				var a := t * 6.0
				zig(c, -0.5 * r, -1.08 * r, -0.5 * r + cos(a) * 0.38 * r, -1.18 * r + sin(a) * 0.14 * r, 3, 0.08 * r, Color("#bff6ff"), maxf(1.0, 0.03 * r))
			if P.act < 0:
				var k: float = -P.act
				var an := 0.2 - k * 0.4
				var n0 := Vector2(0.44 * r - k * 0.26 * r, -0.3 * r - k * 0.44 * r) + Vector2(cos(an), sin(an)) * 0.2 * r
				var f0 := Vector2(0.3 * r + k * 0.04 * r, -0.2 * r + k * 0.2 * r) + Vector2(cos(-0.25), sin(-0.25)) * 0.2 * r
				c.glow((n0.x + f0.x) * 0.5, (n0.y + f0.y) * 0.5, 0.35 * r * k, Color(0.6, 0.95, 1.0), 0.7 * k)
				if k > 0.3:
					zig(c, n0.x, n0.y, f0.x, f0.y, 4, 0.14 * r, Color("#e6fdff"), maxf(1.2, 0.035 * r * k))
			c.restore()

## Music note glyph drawn as shapes (no font dependency).
static func _note(c: Cv, x: float, y: float, s: float, col: Color, double: bool) -> void:
	if col.a <= 0.01: return
	c.begin(); c.oval_path(x - s * 0.18, y - s * 0.08, s * 0.16, s * 0.12, -0.4); c.fill(col)
	c.begin(); c.rect(x - s * 0.05, y - s * 0.75, s * 0.07, s * 0.68); c.fill(col)
	if double:
		c.begin(); c.oval_path(x + s * 0.32, y - s * 0.18, s * 0.16, s * 0.12, -0.4); c.fill(col)
		c.begin(); c.rect(x + s * 0.45, y - s * 0.85, s * 0.07, s * 0.68); c.fill(col)
		c.begin(); c.move(x - s * 0.05, y - s * 0.75); c.line_to(x + s * 0.52, y - s * 0.85); c.line_to(x + s * 0.52, y - s * 0.7); c.line_to(x - s * 0.05, y - s * 0.6); c.close(); c.fill(col)
	else:
		c.begin(); c.move(x + s * 0.02, y - s * 0.75); c.quad(x + s * 0.3, y - s * 0.6, x + s * 0.22, y - s * 0.35); c.quad(x + s * 0.2, y - s * 0.55, x + s * 0.02, y - s * 0.6); c.close(); c.fill(col)

# ---------------- animation system ----------------
const AMP := {"golem": [0.25, 0.6, 0.7], "owl": [0.5, 1, 1], "frog": [0.15, 0.5, 1.3], "tort": [0.35, 1.4, 1.2], "witch": [0.1, 0.6, 0.6], "bees": [0.6, 1.5, 0.8], "cactus": [0, 0.3, 0.4], "moth": [0.9, 1.3, 1.4],
	"courier": [0.85, 1.2, 1.0], "biker": [0, 0.4, 0.5], "hacker": [0.2, 0.8, 0.8], "coach": [0.65, 1, 0.9], "paparazzi": [0.3, 0.8, 0.9],
	"lineman": [0.4, 1, 1], "pyro": [0.3, 1.2, 1], "drone": [0, 0.3, 0.3]}
## Walk cycle length per character; Frames.WALK_LOOP bakes the same loop.
const WALK_PER := {"tort": 0.75, "frog": 0.45, "bees": 0.45, "courier": 0.42, "biker": 0.5, "hacker": 0.62, "pyro": 0.72, "drone": 0.4}

static func pose(anim: String, p: float, t: float, id: String) -> Dictionary:
	var P := {"t": t, "anim": anim, "act": 0.0, "w": null, "hurt": 0.0, "blink": fmod(t, 3.4) < 0.12, "ox": 0.0, "oy": 0.0, "sx": 1.0, "sy": 1.0, "rot": 0.0, "alpha": 1.0, "glowA": 0.0, "ap": null, "arm": 0.0, "hy": 0.0, "hr": 0.0, "lean": 0.0, "by": 0.0, "lv": 1}
	# idle: breathing plus a slow weight shift
	var br := sin(t * 2.4)
	var sway := sin(t * 1.1 + id.length())
	P.sy = 1.0 + br * 0.03; P.sx = 1.0 - br * 0.022; P.rot = sway * 0.018
	if anim == "walk":
		var per: float = WALK_PER.get(id, 0.6)
		var ph := fmod(t, per) / per
		P.w = ph
		if id == "cactus":
			P.rot = sin(ph * TAU) * 0.05; P.oy = -absf(sin(ph * TAU)) * 0.04
		else:
			var h := absf(sin(ph * TAU))
			var land := pow(1.0 - h, 4.0)
			P.oy = -h * 0.16; P.sy = 1.0 + h * 0.05 - land * 0.1; P.sx = 1.0 - h * 0.035 + land * 0.1; P.rot = sin(ph * TAU) * 0.06 + 0.05
	elif anim == "attack":
		P.ap = p
		if p < 0.42:
			var q := eio(p / 0.42)
			P.act = -q; P.rot = -0.16 * q; P.sx = 1.0 + 0.2 * q; P.sy = 1.0 - 0.2 * q; P.ox = -0.14 * q; P.oy = 0.04 * q
		elif p < 0.54:
			var q := eo((p - 0.42) / 0.12)
			P.act = -1.0 + 2.0 * q; P.rot = -0.16 + 0.4 * q; P.sx = 1.2 - 0.42 * q; P.sy = 0.8 + 0.48 * q; P.ox = -0.14 + 0.6 * q; P.oy = 0.04 - 0.1 * q
		else:
			var q := (p - 0.54) / 0.46
			var b := back(q)
			var wob := sin(q * PI * 3.0) * (1.0 - q) * 0.06
			P.act = 1.0 - eio(q); P.rot = 0.24 * (1.0 - b); P.sx = 0.78 + 0.22 * b + wob; P.sy = 1.28 - 0.28 * b - wob; P.ox = 0.46 * (1.0 - b); P.oy = -0.06 * (1.0 - b)
	elif anim == "hit":
		var q := p
		var imp := eo(q / 0.12) if q < 0.12 else 1.0 - eio(minf(1.0, (q - 0.12) / 0.5))
		P.hurt = 1.0 if q < 0.15 else maxf(0.0, 1.0 - (q - 0.15) / 0.35)
		P.ox = -0.32 * imp; P.rot = -0.25 * imp
		var spr := sin(q * 22.0) * pow(1.0 - q, 2.0) * 0.18
		P.sx = 1.0 + 0.26 * imp + spr; P.sy = 1.0 - 0.24 * imp - spr
	elif anim == "death":
		var q := p
		P.hurt = 1.0; P.oy = -sin(minf(1.0, q * 1.6) * PI) * 0.6; P.rot = -eio(q) * 1.7
		var pop := 1.0 + q * 2.5 if q < 0.1 else 1.0
		P.sx = pop * (1.0 - eio(maxf(0.0, q - 0.25) / 0.75)); P.sy = P.sx
		P.alpha = 1.0 - pow(maxf(0.0, q - 0.45) / 0.55, 2.0)
	elif anim == "fuse":
		var q := p
		var h := sin(q * PI)
		P.oy = -h * 0.6; P.glowA = h
		var s := 1.0 - q / 0.15 * 0.2 if q < 0.15 else (0.8 + 0.35 * eo((q - 0.15) / 0.35) if q < 0.5 else 1.15 - 0.15 * back((q - 0.5) / 0.5))
		P.sx = s * 1.12 if q < 0.15 else s; P.sy = s; P.rot = sin(q * TAU) * 0.08
	# rig: per-part motion (lean, torso drop, head lag, arm swing)
	var A: Array = AMP.get(id, [0.4, 1, 1])
	if anim == "walk" and P.w != null:
		P.arm = sin(P.w * TAU) * A[0]; P.hy = -absf(sin((P.w - 0.14) * TAU)) * 0.035 * A[1]; P.hr = sin((P.w - 0.2) * TAU) * 0.05 * A[2]
	elif anim == "idle":
		P.arm = sin(t * 1.3) * 0.05 * A[0] * 2.0; P.hy = sin(t * 2.4 - 0.9) * 0.014 * A[1]; P.hr = sin(t * 0.9) * 0.04 * A[2]
	elif anim == "attack":
		var a: float = P.act
		P.hr = (0.1 * -a if a < 0 else -sin(a * PI) * 0.2) * A[2]; P.hy = (0.03 * -a if a < 0 else -0.02 * a) * A[1]; P.arm = 0.15 * a if a < 0 else 0.0
	elif anim == "hit":
		P.hr = -0.35 * P.hurt * A[2]; P.hy = 0.02 * P.hurt
	# per-character personality
	var W := anim == "walk"
	var act: float = P.act
	match id:
		"golem":
			if W: P.oy *= 0.45; P.rot = sin(P.w * TAU) * 0.03; P.sy -= 0.03
			P.rot *= 0.6
		"owl":
			if W: P.rot = sin(P.w * TAU) * 0.13; P.ox = sin(P.w * TAU) * 0.05; P.oy *= 0.6
			if anim == "attack":
				P.sx = 1.0; P.sy = 1.0; P.oy = 0.0
				if act <= 0: P.rot = 0.05 * -act; P.ox = 0.02 * -act
				else:
					var k := act * act
					P.rot = -0.22 * k; P.ox = -0.16 * k; P.sy = 1.0 - 0.04 * k
		"frog":
			if W: P.oy = sin(t * 3.0) * 0.015; P.sx = 1.0; P.sy = 1.0; P.rot = 0.2 + sin(t * 3.0) * 0.02
			if act < 0: P.rot -= 0.14 * -act
		"tort":
			if anim == "idle":
				var h := absf(sin(t * 4.0))
				P.oy = -h * 0.05; P.rot = sin(t * 4.0) * 0.05
			if act > 0: P.oy -= sin(act * PI) * 0.35
			if act < 0: P.sy -= 0.06 * -act; P.sx += 0.06 * -act
		"witch":
			if W: P.w = null; P.oy = sin(t * 2.0) * 0.06 - 0.06; P.sx = 1.0; P.sy = 1.0; P.rot = sin(t * 1.5) * 0.04
			if anim == "idle": P.rot = sin(t * 1.2) * 0.03
		"bees":
			if W:
				var ph := fmod(t, 0.9) / 0.9
				P.w = ph; P.oy = -absf(sin(ph * TAU)) * 0.05; P.rot = sin(ph * TAU) * 0.14 + 0.1; P.sy = 1.0 - absf(cos(ph * TAU)) * 0.04
		"cactus":
			if anim == "idle":
				var q := floorf(t * 5.0) / 5.0
				P.rot = sin(q * 3.0) * 0.02; P.sy = 1.0 + signf(sin(t * 2.4)) * 0.015; P.sx = 1.0
			if anim == "attack":
				P.act = roundf(P.act * 4.0) / 4.0; P.ox = roundf(P.ox * 5.0) / 5.0
		"moth":
			if W:
				var ph := fmod(t, 0.32) / 0.32
				P.w = ph; P.oy = -absf(sin(ph * TAU)) * 0.07; P.rot = sin(t * 9.0) * 0.05 + 0.08
			if anim == "idle" and fmod(t, 2.7) < 0.15: P.rot += 0.07
			if anim == "attack":
				if act <= 0: P.rot = 0.04 * -act; P.ox = 0.0; P.sx = 1.0 + 0.04 * -act; P.sy = 1.0 - 0.04 * -act
				else:
					var k := act * act
					P.rot = -0.18 * k; P.ox = -0.14 * k; P.sx = 1.0; P.sy = 1.0
		"courier":
			if W:
				# sprint: a flight phase between strides, leaning into it
				var h := absf(sin(P.w * TAU))
				P.oy = -h * 0.22; P.rot = sin(P.w * TAU) * 0.04 + 0.17
			elif anim == "idle":
				# bouncing on the toes, rolling the neck, ready to go
				var u := fposmod(t, 2.0) / 2.0
				var h := absf(sin(u * TAU * 2.0))
				var land := pow(1.0 - h, 4.0)
				P.oy = -h * 0.07; P.sy = 1.0 + h * 0.04 - land * 0.1; P.sx = 1.0 - h * 0.03 + land * 0.08
				P.hr = sin(u * TAU) * 0.08
				P.blink = P.blink or absf(u - 0.8125) < 0.02
		"biker":
			if W: P.oy = sin(P.w * TAU * 2.0) * 0.008; P.rot = 0.0; P.sx = 1.0; P.sy = 1.0
			if anim == "attack": P.rot = 0.0; P.sx = 1.0; P.sy = 1.0; P.oy = 0.0
			if anim == "idle": P.rot *= 0.3; P.sx = 1.0; P.sy = 1.0 + (P.sy - 1.0) * 0.3
		"hacker":
			if anim == "attack":
				P.sx = 1.0; P.sy = 1.0; P.oy = 0.0
				P.ox = 0.04 * act if act > 0 else 0.0; P.rot = 0.04 * act if act > 0 else -0.03 * act
			if W:
				# hunched shuffle, still typing on the go
				P.oy *= 0.55; P.rot = sin(P.w * TAU) * 0.03 + 0.09; P.hr += 0.05
			elif anim == "idle":
				var u := fposmod(t, 2.0) / 2.0
				var ent := hacker_enter(u)
				var imp := hacker_slam(u)
				# nods to the beat while typing, rears back for Enter, slams it
				P.hy = absf(sin(u * TAU * 2.0)) * 0.016 * (1.0 - ent)
				P.hr = sin(u * TAU * 2.0) * 0.03 - ent * 0.12 + imp * 0.08
				P.rot = -ent * 0.06 + imp * 0.09
				P.sy -= imp * 0.07; P.sx += imp * 0.04
		"paparazzi":
			if anim == "attack":
				P.sx = 1.0; P.sy = 1.0; P.oy = 0.0
				if act <= 0: P.rot = 0.04 * -act; P.ox = -0.03 * -act
				else:
					var k := act * act
					P.rot = -0.1 * k; P.ox = -0.08 * k
		"coach":
			if anim == "attack": P.ox *= 0.5
			if W:
				# brisk march: springy bounce, chest out
				var h := absf(sin(P.w * TAU))
				P.oy = -h * 0.2; P.rot = sin(P.w * TAU) * 0.08 + 0.03
			elif anim == "idle":
				var u := fposmod(t, 2.0) / 2.0
				# knees dip for the toss and the catch, up on the toes for the whistle
				var dip := env(u, 0.0, 0.05, 0.07, 0.13) + env(u, 0.43, 0.47, 0.5, 0.58) * 0.8
				var wh := env(u, 0.6, 0.66, 0.82, 0.9)
				P.sy -= dip * 0.08; P.sx += dip * 0.05; P.oy -= wh * 0.03
				var q := clampf((u - COACH_FLY[0]) / (COACH_FLY[1] - COACH_FLY[0]), 0.0, 1.0)
				P.hr += -sin(q * PI) * 0.2 - wh * 0.05
				P.blink = P.blink or absf(u - 0.5625) < 0.02
		"lineman":
			if W:
				# heavy tread: low bounce, the weight lands hard
				var h := absf(sin(P.w * TAU))
				var land := pow(1.0 - h, 4.0)
				P.oy = -h * 0.07; P.sy = 1.0 + h * 0.03 - land * 0.15; P.sx = 1.0 - h * 0.02 + land * 0.12; P.rot = sin(P.w * TAU) * 0.035 + 0.07
			elif anim == "idle":
				var u := fposmod(t, 2.0) / 2.0
				var spk := env(u, 0.47, 0.5, 0.52, 0.6)
				# flinches at his own test spark
				P.hr -= spk * 0.12; P.oy -= spk * 0.03; P.rot -= spk * 0.05
				P.blink = P.blink or absf(u - 0.5) < 0.02
		"pyro":
			if W: P.oy *= 0.5; P.rot = sin(P.w * TAU) * 0.03 + 0.03
			if anim == "attack": P.ox *= 0.4; P.rot *= 0.6
		"drone":
			if anim == "idle" or W or anim == "attack":
				P.sx = 1.0; P.sy = 1.0
				P.oy = (sin(P.w * TAU) * 0.03 - 0.05) if W else (sin(t * PI) * 0.06 - 0.05)
				P.rot = 0.18 if W else 0.0
				if anim == "attack": P.ox = -0.1 * act if act > 0 else 0.03 * act; P.rot = -0.12 * act if act > 0 else 0.0
	return P

static func draw_body(c: Cv, id: String, r: float, P: Dictionary) -> void:
	match id:
		"golem": d_golem(c, r, P)
		"frog": d_frog(c, r, P)
		"owl": d_owl(c, r, P)
		"tort": d_tort(c, r, P)
		"witch": d_witch(c, r, P)
		"bees": d_bees(c, r, P)
		"cactus": d_cactus(c, r, P)
		"moth": d_moth(c, r, P)
		"courier": d_courier(c, r, P)
		"biker": d_biker(c, r, P)
		"hacker": d_hacker(c, r, P)
		"coach": d_coach(c, r, P)
		"paparazzi": d_paparazzi(c, r, P)
		"lineman": d_lineman(c, r, P)
		"pyro": d_pyro(c, r, P)
		"drone": d_drone(c, r, P)
	x_overlay(id, c, r, P)

## Effects that belong to an animation, drawn in world space (stateless, from progress p).
static func fx(c: Cv, id: String, lv: int, anim: String, p: float, t: float, x: float, y: float, r: float, side: String) -> void:
	var f := -1.0 if side == "b" else 1.0
	LW = maxf(1.4, r * 0.085)
	c.save(); c.translate(x, y); c.scale(f, 1)
	if anim == "attack" and p > 0.42:
		var q := (p - 0.42) / 0.58
		if id == "owl" and q < 0.5:
			var by := -0.44 * r
			var bx := 1.4 * r + (0.25 * r if lv == 3 else (0.1 * r if lv == 2 else 0.0))
			if q < 0.12:
				c.glow(bx, by, 0.5 * r, Color(1, 0.78, 0.35), 1.0 - q / 0.12)
				star(c, bx + 0.05 * r, by, 0.28 * r * (1.0 - q / 0.12) + 0.06 * r, 6, Color("#ffe9a8"))
			var s2 := q / 0.5
			var tx := bx + s2 * 5.0 * r
			c.begin(); c.move(tx - 1.1 * r, by); c.line_to(tx, by); c.stroke(Color(1, 0.95, 0.77, 1.0 - s2 * 0.6), maxf(1.5, 0.05 * r))
			for i in 3:
				dot(c, bx - 0.1 * r + i * 0.12 * r, by - q * r * 0.5 - i * 0.05 * r, (0.08 + q * 0.3) * r, Color(0.85, 0.83, 0.8, maxf(0.0, 0.5 - q)))
		if id == "tort" and q < 0.7:
			var k := q / 0.7
			var wc := Color("#ff2e8a") if lv == 3 else (Color("#38e05a") if lv == 2 else Color("#ffb03a"))
			for i in 3:
				var kk := maxf(0.0, k - i * 0.12)
				if kk <= 0: continue
				c.begin(); c.arc(-0.3 * r, -0.5 * r, r * (0.5 + kk * 3.2), -0.7, 0.7); c.stroke(Color(wc, maxf(0.0, 1.0 - kk) * 0.9), maxf(2.0, 0.09 * r * (1.0 - kk)))
			if q < 0.2:
				_note(c, 0.9 * r, -1.3 * r - q * r, 0.35 * r, Color(1, 1, 1, 1.0 - q / 0.2), false)
				_note(c, -0.6 * r, -1.5 * r - q * r, 0.35 * r, Color(1, 1, 1, 1.0 - q / 0.2), true)
		if id == "golem" and q < 0.35:
			var k := q / 0.35
			star(c, 0.95 * r, 0.15 * r, 0.45 * r * (1.0 - k) + 0.12 * r, 8, Color("#c8f6ff") if lv >= 2 else Color("#fff6b0"))
			if lv >= 2:
				c.begin()
				for i in 5:
					var a := i * 1.26
					c.move(0.95 * r, 0.15 * r); c.line_to(0.95 * r + cos(a) * 0.7 * r * (0.5 + k), 0.15 * r + sin(a) * 0.7 * r * (0.5 + k))
				c.stroke(Color(0.62, 0.96, 1.0, 1.0 - k), 2.0)
		if id == "frog" and q < 0.35:
			c.begin(); c.arc(1.5 * r, 0.1 * r, 0.5 * r, -1, 1); c.stroke(Color(1, 1, 1, 1.0 - q / 0.35), LW * 1.5)
			star(c, 1.95 * r, 0.07 * r, 0.18 * r * (1.0 - q), 4, Color.WHITE)
		if id == "witch" and q < 0.8:
			for i in 9:
				var s := q / 0.8
				var a := i * 0.7
				var col := (Color("#d9c2ff") if lv == 3 else (Color("#9ffff2") if lv == 2 else Color("#ffc2ea"))) if i % 2 == 1 else Color.WHITE
				dot(c, 0.6 * r + s * 2.6 * r + cos(a) * 0.3 * r * s, -0.4 * r + sin(a + s * 3.0) * 0.45 * r, (0.06 + 0.05 * (i % 3)) * r, Color(col, 1.0 - s))
		if (id == "bees" or id == "cactus") and q < 0.3:
			star(c, 1.55 * r if id == "bees" else 0.85 * r, 0.0 if id == "bees" else -0.05 * r, 0.3 * r * (1.0 - q / 0.3) + 0.1 * r, 6, Color("#fff6b0"))
		if id == "moth" and q < 0.7:
			var s2 := q / 0.7
			var ox := 0.9 * r + s2 * 3.2 * r
			var oy := -0.28 * r + sin(s2 * PI) * -0.2 * r
			var g := Color("#b6ff3a") if lv == 3 else Color("#7dff6a")
			c.glow(ox, oy, 0.5 * r, Color(g, 0.95), 1.0 - s2 * 0.5)
			c.save(); c.translate(ox, oy); c.rotate(t * 6.0)
			c.begin()
			for k in 8:
				var a := k / 8.0 * TAU
				var rr := (0.12 if k % 2 == 1 else 0.2) * r
				if k == 0: c.move(cos(a) * rr, sin(a) * rr)
				else: c.line_to(cos(a) * rr, sin(a) * rr)
			c.close(); c.fill(g); c.stroke(INK, 1.5)
			c.restore()
			for i in 4:
				dot(c, ox - i * 0.25 * r, oy + sin(i * 2.0 + t * 5.0) * 0.1 * r, 0.05 * r, Color(0.49, 1, 0.42, maxf(0.0, 0.8 - s2)))
		if id == "courier" and q < 0.3:
			var k := q / 0.3
			star(c, 1.15 * r, -0.12 * r, 0.32 * r * (1.0 - k) + 0.1 * r, 6, Color("#ff9cf6") if lv == 3 else Color("#fff6b0"))
		if id == "biker" and q < 0.45:
			var k := q / 0.45
			for i in 3:
				puff(c, -0.9 * r - k * 0.6 * r - i * 0.2 * r, 0.85 * r - i * 0.06 * r, (0.12 + k * 0.15) * r, (1.0 - k) * 0.7, Color("#d8c3a5"))
			if q < 0.3: star(c, 1.35 * r, 0.35 * r, 0.4 * r * (1.0 - q / 0.3) + 0.12 * r, 8, Color("#fff6b0"))
		if id == "paparazzi" and q < 0.4:
			var k := q / 0.4
			c.glow(0.3 * r, -1.05 * r, 1.6 * r, Color(1, 1, 0.95), (1.0 - k) * 0.95)
			star(c, 0.3 * r, -1.05 * r, 0.45 * r * (1.0 - k) + 0.08 * r, 8, Color.WHITE)
		if id == "lineman" and q < 0.35:
			var k := q / 0.35
			c.glow(0.62 * r, -0.42 * r, 0.5 * r, Color(0.6, 0.95, 1.0), 1.0 - k)
			star(c, 0.62 * r, -0.42 * r, 0.3 * r * (1.0 - k) + 0.08 * r, 6, Color("#e6fdff"))
		if id == "hacker" and q < 0.7:
			var k := q / 0.7
			var gc := Color("#33f0ff") if lv == 3 else (Color("#5dff7a") if lv == 2 else Color("#9fe6ff"))
			for i in 3:
				var kk := k - i * 0.15
				if kk <= 0.0 or kk >= 1.0: continue
				c.begin(); c.arc(0.55 * r, -0.45 * r, (0.25 + kk * 0.9) * r, -0.7, 0.7); c.stroke(Color(gc, (1.0 - kk) * 0.9), maxf(1.5, 0.07 * r))
		if (id == "coach" or id == "pyro") and q < 0.3:
			var k := q / 0.3
			c.begin(); c.arc(0.3 * r, -0.6 * r, 0.7 * r, -1.9, -0.4); c.stroke(Color(1, 1, 1, (1.0 - k) * 0.8), maxf(1.5, 0.06 * r))
			if id == "pyro": star(c, 0.75 * r, -1.0 * r, 0.16 * r * (1.0 - k) + 0.05 * r, 6, Color("#ffd23a"), true)
		if id == "drone" and q < 0.25:
			var k := q / 0.25
			c.glow(0.5 * r, -0.14 * r, 0.4 * r, Color(1, 0.5, 0.4) if lv == 1 else Color(0.5, 1, 0.9), 1.0 - k)
			star(c, 0.52 * r, -0.14 * r, 0.2 * r * (1.0 - k) + 0.05 * r, 5, Color("#fff6b0"))
	if anim == "hit" and p < 0.4:
		star(c, 0.7 * r, -0.1 * r, r * 0.5 * (1.0 - p / 0.4) + 0.1 * r, 8, Color("#fff6b0"))
	if anim == "death":
		var q := p
		var team := Color("#ff4d6a") if side == "b" else Color("#3aa8ff")
		var cols := [Color("#ffd23a"), Color("#ff7eb6"), Color("#7ee0ff"), Color("#9dff8a"), team]
		for i in 16:
			var a := i * 2.39996
			var v := (1.2 + (i % 4) * 0.35) * r
			var s := eo(minf(1.0, q * 1.2))
			c.save(); c.translate(cos(a) * v * s, -r * 0.2 + sin(a) * v * s + q * q * r * 0.8); c.rotate(a + q * 8.0)
			c.fill_rect(-0.07 * r, -0.04 * r, 0.14 * r, 0.08 * r, Color(cols[i % 5], maxf(0.0, 1.0 - q * 1.1)))
			c.restore()
		if q > 0.3 and q < 0.9:
			var k := (q - 0.3) / 0.6
			for i in 5:
				dot(c, cos(i * 1.3) * 0.4 * r * (1.0 + k), 0.4 * r - k * 0.3 * r + sin(i * 1.3) * 0.2 * r, (0.25 + 0.2 * k) * r, Color(0.95, 0.94, 0.9, (1.0 - k) * 0.85))
	if anim == "fuse":
		var q := p
		if q > 0.4 and q < 0.75:
			var k := (q - 0.4) / 0.35
			c.begin(); c.circle(0, 0, r * (0.6 + k * 1.6)); c.stroke(Color(GOLD, 1.0 - k), LW * 2.0)
		if q >= 0.25:
			for i in 7:
				var s := fmod(q * 1.3 + i / 7.0, 1.0)
				var sx := cos(i * 2.1) * r * 1.1
				var sy := r * 0.6 - s * 2.4 * r
				var al := minf(1.0, (1.0 - s) * 1.5) * (1.0 if q < 0.95 else 0.0)
				c.glow(sx, sy, 0.35 * r, Color(1, 0.9, 0.47, 0.9), al)
				c.save(); c.alpha = al; star(c, sx, sy, 0.18 * r, 5, Color("#fff3b0"), true); c.restore()
	c.restore()
