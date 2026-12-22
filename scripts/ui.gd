class_name UI
extends RefCounted
## Toy-box UI kit: cream panels, ink outlines, chunky gold buttons.

const INK := Color("#1d1a2b")
const CREAM := Color("#fff6e3")
const GOLD := Color("#ffc93c")
const YOU := Color("#3aa8ff")
const RIV := Color("#ff4d6a")
const BROWN := Color("#2a160a")
const MUTE := Color("#5c2a10")
const GREEN := Color("#5fd36a")
const GEM := Color("#7ee0ff")

static var _title: Font
static var _body: Font
static var _bold: Font

static var _rubik: Font

## Lilita One for Latin; it has no Cyrillic, so Russian uses Rubik ExtraBold.
static func title_font() -> Font:
	if Save.lang() == "ru":
		if _rubik == null:
			var f := FontVariation.new()
			f.base_font = load("res://fonts/Rubik-Var.ttf")
			f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
			_rubik = f
		return _rubik
	if _title == null:
		_title = load("res://fonts/LilitaOne-Regular.ttf")
		var fb := FontVariation.new()
		fb.base_font = load("res://fonts/Rubik-Var.ttf")
		fb.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
		(_title as FontFile).fallbacks = [fb]
	return _title

static func body_font() -> Font:
	if _body == null:
		var f := FontVariation.new()
		f.base_font = load("res://fonts/Nunito-Var.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 650}
		_body = f
	return _body

static func bold_font() -> Font:
	if _bold == null:
		var f := FontVariation.new()
		f.base_font = load("res://fonts/Nunito-Var.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 850}
		_bold = f
	return _bold

static func box(bg: Color, radius: int = 16, border: int = 3, bottom: int = 6, border_col: Color = INK) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border_col
	s.set_border_width_all(border)
	s.border_width_bottom = bottom
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14; s.content_margin_right = 14
	s.content_margin_top = 10; s.content_margin_bottom = 10 + (bottom - border)
	s.anti_aliasing = true
	return s

static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 26
	t.set_color("font_color", "Label", BROWN)
	t.set_font("font", "Button", title_font())
	t.set_font_size("font_size", "Button", 32)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(st, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(INK, 0.45))
	var lb := StyleBoxFlat.new()
	lb.bg_color = Color.WHITE
	lb.border_color = INK
	lb.set_border_width_all(3)
	lb.set_corner_radius_all(12)
	lb.content_margin_left = 14; lb.content_margin_right = 14; lb.content_margin_top = 8; lb.content_margin_bottom = 8
	t.set_stylebox("normal", "LineEdit", lb)
	t.set_stylebox("focus", "LineEdit", lb)
	t.set_color("font_color", "LineEdit", INK)
	t.set_font("font", "LineEdit", bold_font())
	t.set_font_size("font_size", "LineEdit", 30)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(INK, 0.25)
	sb.set_corner_radius_all(6)
	t.set_stylebox("scroll", "VScrollBar", sb)
	var gr := StyleBoxFlat.new()
	gr.bg_color = Color(INK, 0.6)
	gr.set_corner_radius_all(6)
	t.set_stylebox("grabber", "VScrollBar", gr)
	t.set_stylebox("grabber_highlight", "VScrollBar", gr)
	t.set_stylebox("grabber_pressed", "VScrollBar", gr)
	return t

static func button(text: String, bg: Color = GOLD, font_size: int = 32, min_h: int = 84) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, min_h)
	b.add_theme_font_size_override("font_size", font_size)
	var n := box(bg, 18, 3, 8)
	var h := box(bg.lightened(0.08), 18, 3, 8)
	var p := box(bg.darkened(0.06), 18, 3, 3)
	p.content_margin_top += 5
	var dis := box(bg.lerp(Color(0.7, 0.7, 0.7), 0.6), 18, 3, 8)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("hover_pressed", p)
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func(): Sfx.play("tap"))
	return b

static func panel(bg: Color = CREAM, radius: int = 20) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, radius, 3, 8))
	return p

static func label(text: String, size: int = 26, color: Color = BROWN, font: Font = null, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font: l.add_theme_font_override("font", font)
	l.horizontal_alignment = align
	return l

static func title(text: String, size: int = 48, color: Color = INK) -> Label:
	return label(text, size, color, title_font(), HORIZONTAL_ALIGNMENT_CENTER)

## Big outlined display text (banners, numbers).
static func outlined(text: String, size: int, color: Color = CREAM) -> Label:
	var l := label(text, size, color, title_font(), HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", maxi(6, size / 6))
	l.add_theme_color_override("font_shadow_color", INK)
	l.add_theme_constant_override("shadow_offset_y", maxi(3, size / 12))
	l.add_theme_constant_override("shadow_offset_x", 0)
	return l

## Red counter on the corner of a button; replaces an earlier one, 0 removes it.
static func badge(on: Control, n: int) -> void:
	var b: Badge = on.get_node_or_null("Badge")
	if n <= 0:
		if b: b.visible = false
		return
	if b == null:
		b = Badge.new()
		b.name = "Badge"
		on.add_child(b)
		b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		b.offset_left = -30; b.offset_right = 6; b.offset_top = -8; b.offset_bottom = 28
	b.visible = true
	b.n = n
	b.queue_redraw()

class Badge extends Control:
	var n := 1
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c, 18.0, INK, true, -1.0, true)
		draw_circle(c, 15.5, RIV, true, -1.0, true)
		var s := str(n) if n < 10 else "9+"
		var f := UI.title_font()
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_string(f, c + Vector2(-w / 2.0, 7), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)

static func vbox(sep: int = 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep: int = 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

static func margin(c: Control, l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	m.add_child(c)
	return m

static func spacer(h: int = 0, expand: bool = true) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	if expand: c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c

## A pill with an icon drawn in code and a value (coins, gems, trophies).
static func pill(kind: String, value: String, size: int = 26) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(Color(INK, 0.82), 999, 0, 0)
	s.content_margin_left = 8; s.content_margin_right = 16; s.content_margin_top = 4; s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	var h := hbox(6)
	var ic := Icon.new()
	ic.kind = kind
	ic.custom_minimum_size = Vector2(size + 8, size + 8)
	h.add_child(ic)
	var l := label(value, size, CREAM, title_font())
	l.name = "Value"
	h.add_child(l)
	p.add_child(h)
	return p

## Small vector icons so the UI needs no image assets.
class Icon extends Control:
	var kind := "coin"
	var col := Color.WHITE
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var s := minf(size.x, size.y)
		var c := size / 2.0
		var cv := Cv.new(self)
		cv.translate(c.x, c.y)
		var k := s / 40.0
		cv.scale(k, k)
		Critters.LW = 2.5
		match kind:
			"coin":
				Critters.oval(cv, 0, 0, 15, 15, Color("#ffc93c"))
				cv.begin(); cv.circle(0, 0, 9); cv.stroke(Color("#c98a12"), 2.5)
			"gem":
				Critters.form(cv, func(): cv.begin(); cv.move(-14, -4); cv.line_to(-7, -13); cv.line_to(7, -13); cv.line_to(14, -4); cv.line_to(0, 15); cv.close(), Color("#7ee0ff"), 0, 0, 15)
				cv.begin(); cv.move(-14, -4); cv.line_to(14, -4); cv.stroke(Critters.INK, 2.0)
			"trophy":
				Critters.form(cv, func(): cv.begin(); cv.move(-12, -15); cv.line_to(12, -15); cv.line_to(10, -2); cv.quad(0, 8, -10, -2); cv.close(), Color("#ffc93c"), 0, -6, 13)
				cv.begin(); cv.rect(-3, 3, 6, 7); cv.fill(Color("#ffc93c")); cv.stroke(Critters.INK, 2.0)
				Critters.form(cv, func(): cv.begin(); cv.round_rect(-10, 10, 20, 6, 2), Color("#c98a12"), 0, 13, 8, {"spec": false})
			"card":
				Critters.form(cv, func(): cv.begin(); cv.round_rect(-11, -15, 22, 30, 4), Color("#fff6e3"), 0, 0, 15, {"spec": false})
				Critters.star(cv, 0, 0, 7, 5, Color("#ffc93c"))
			"heart", "heart_off":
				var hc := col if kind == "heart" else Color(1, 1, 1, 0.18)
				cv.begin(); cv.move(0, 15); cv.line_to(-13, 2); cv.bez(-20, -6, -10, -18, 0, -8); cv.bez(10, -18, 20, -6, 13, 2); cv.close()
				cv.fill(hc); cv.stroke(Critters.INK, 3.0)
			"gift":
				Critters.form(cv, func(): cv.begin(); cv.round_rect(-14, -4, 28, 18, 3), Color("#ff6a8a"), 0, 5, 14)
				Critters.form(cv, func(): cv.begin(); cv.round_rect(-16, -11, 32, 8, 3), Color("#ff8aa4"), 0, -7, 14, {"spec": false})
				cv.begin(); cv.rect(-3, -11, 6, 25); cv.fill(Color("#ffc93c"))
			"gear":
				cv.begin()
				for i in 16:
					var a := i / 16.0 * TAU
					var rr := 15.0 if i % 2 == 0 else 11.0
					if i == 0: cv.move(cos(a) * rr, sin(a) * rr)
					else: cv.line_to(cos(a) * rr, sin(a) * rr)
				cv.close(); cv.fill(Color("#d8dde6")); cv.stroke(Critters.INK, 2.5)
				cv.begin(); cv.circle(0, 0, 5); cv.fill(Critters.INK)
			"swords":
				for s2 in [-1.0, 1.0]:
					cv.save(); cv.rotate(s2 * 0.75)
					Critters.form(cv, func(): cv.begin(); cv.round_rect(-2.5, -17, 5, 24, 2), Color("#e9eef5"), 0, -5, 12, {"spec": false})
					cv.begin(); cv.rect(-7, 6, 14, 4); cv.fill(Color("#ffc93c")); cv.stroke(Critters.INK, 2.0)
					cv.restore()
			"lock":
				cv.begin(); cv.arc(0, -4, 8, PI, TAU); cv.stroke(Critters.INK, 4.0)
				Critters.form(cv, func(): cv.begin(); cv.round_rect(-11, -4, 22, 17, 3), Color("#ffc93c"), 0, 4, 12, {"spec": false})
			"check":
				cv.begin(); cv.move(-11, 0); cv.line_to(-3, 9); cv.line_to(12, -10); cv.stroke(Critters.INK, 9.0); cv.stroke(Color("#5fd36a"), 5.0)
			"up":
				cv.begin(); cv.move(0, -14); cv.line_to(13, 2); cv.line_to(5, 2); cv.line_to(5, 14); cv.line_to(-5, 14); cv.line_to(-5, 2); cv.line_to(-13, 2); cv.close()
				cv.fill(Color("#5fd36a")); cv.stroke(Critters.INK, 2.5)
			"pause":
				for x in [-7.0, 7.0]:
					cv.begin(); cv.round_rect(x - 4, -12, 8, 24, 2); cv.fill(Color.WHITE); cv.stroke(Critters.INK, 2.5)
			"chest", "chest_open":
				# wooden chest with gold bands; open: lid tipped back, coins on top
				var open := kind == "chest_open"
				if open:
					Critters.form(cv, func(): cv.begin(); cv.move(-16, -2); cv.line_to(-13, -20); cv.line_to(13, -20); cv.line_to(16, -2); cv.close(), Color("#8a4a22"), 0, -11, 15, {"spec": false})
				Critters.form(cv, func(): cv.begin(); cv.round_rect(-17, -3, 34, 18, 3), Color("#c0743a"), 0, 6, 16)
				if open:
					Critters.oval(cv, -7, -4, 6, 4, Color("#ffc93c"), 0.0, {"spec": false})
					Critters.oval(cv, 6, -4, 6, 4, Color("#ffc93c"), 0.0, {"spec": false})
					Critters.oval(cv, 0, -8, 6, 4, Color("#ffe07a"), 0.0, {"spec": false})
				else:
					Critters.form(cv, func(): cv.begin(); cv.move(-17, -3); cv.line_to(-17, -8); cv.quad(0, -21, 17, -8); cv.line_to(17, -3); cv.close(), Color("#d9894a"), 0, -9, 16, {"spec": false})
					cv.begin(); cv.rect(-18, -5, 36, 5); cv.fill(Color("#ffc93c")); cv.stroke(Critters.INK, 2.0)
					cv.begin(); cv.round_rect(-4, -7, 8, 10, 2); cv.fill(Color("#ffe07a")); cv.stroke(Critters.INK, 2.0)
				for x in [-11.0, 11.0]:
					cv.begin(); cv.rect(x - 2.5, 0 if not open else 1, 5, 15 if not open else 14); cv.fill(Color("#ffc93c")); cv.stroke(Critters.INK, 1.5)
