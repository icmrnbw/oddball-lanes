extends Control
## App shell: background, resource bar, bottom tabs and screen routing.

var bg: ColorRect
var content: Control
var _col: VBoxContainer
## Notch and gesture-bar insets, in UI units.
var _safe_top := 0.0
var _safe_bottom := 0.0
var topbar: Control
var navbar: Control
var current: Control
var current_name := ""
var toast_layer: Control
var _coins_lbl: Label
var _gems_lbl: Label
var _tr_lbl: Label
var _name_lbl: Label
var _avatar: AvatarView
var _nav_buttons := {}
var _overlays: Array = []
var _back_t := -10000

const TABS := ["shop", "units", "home", "quests", "profile"]

func _ready() -> void:
	# Android's back button must not kill the app; _on_back() decides what it does
	get_tree().set_quit_on_go_back(false)
	theme = UI.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg = preload("res://scripts/bg.gd").new()
	add_child(bg)
	var col := UI.vbox(0)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(col)
	_col = col
	topbar = _build_topbar()
	col.add_child(topbar)
	content = Control.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(content)
	navbar = _build_navbar()
	col.add_child(navbar)
	toast_layer = Control.new()
	toast_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_layer)
	Save.changed.connect(_refresh_bar)
	get_tree().root.size_changed.connect(_safe_area)
	_safe_area()
	_refresh_bar()
	go("home")

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_on_back()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			# the OS may kill a paused app: keep the save fresh and stop the match
			Save.save_game()
			if current and current.has_method("on_app_paused"):
				current.call("on_app_paused")
		NOTIFICATION_APPLICATION_RESUMED:
			if Save.refresh_daily() and current_name in ["home", "quests", "shop"]:
				go(current_name)

## Android back: close the top overlay, then let the screen handle it, then go home.
func _on_back() -> void:
	while not _overlays.is_empty():
		var o = _overlays.pop_back()
		if is_instance_valid(o) and o.is_inside_tree():
			o.queue_free()
			return
	if current and current.has_method("on_back") and current.call("on_back"):
		return
	if current_name == "home":
		var now := Time.get_ticks_msec()
		if now - _back_t < 2200:
			Save.save_game()
			get_tree().quit()
			return
		_back_t = now
		toast(Save.L("Нажми «Назад» ещё раз для выхода", "Press Back again to exit"))
		return
	go("home")

## Shows a full-screen layer above the app that the back button closes first.
func push_overlay(n: Control) -> void:
	add_child(n)
	_overlays.append(n)

func _safe_area() -> void:
	# keep the UI clear of notches and gesture bars
	var safe := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	if win.y <= 0 or safe.size.y <= 0:
		return
	var k := get_viewport_rect().size.y / float(win.y)
	var top := maxf(0.0, safe.position.y * k)
	var bottom := maxf(0.0, (win.y - safe.end.y) * k)
	(topbar as MarginContainer).add_theme_constant_override("margin_top", int(10 + top))
	(navbar as MarginContainer).add_theme_constant_override("margin_bottom", int(10 + bottom))
	_safe_top = top
	_safe_bottom = bottom
	_inset()

## Matches have no top bar or tabs to absorb the notch, so the whole column moves.
func _inset() -> void:
	var full := not topbar.visible
	_col.offset_top = _safe_top if full else 0.0
	_col.offset_bottom = -_safe_bottom if full else 0.0

func _build_topbar() -> MarginContainer:
	var h := UI.hbox(10)
	var prof := Button.new()
	prof.flat = true
	prof.focus_mode = Control.FOCUS_NONE
	prof.custom_minimum_size = Vector2(0, 76)
	prof.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ph := UI.hbox(10)
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_avatar = AvatarView.new()
	_avatar.custom_minimum_size = Vector2(72, 72)
	ph.add_child(_avatar)
	var pv := UI.vbox(0)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_lbl = UI.label("", 26, UI.INK, UI.title_font())
	_name_lbl.clip_text = true
	_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	pv.add_child(_name_lbl)
	var trh := UI.hbox(4)
	var ti := UI.Icon.new(); ti.kind = "trophy"; ti.custom_minimum_size = Vector2(30, 30)
	trh.add_child(ti)
	_tr_lbl = UI.label("", 24, UI.INK, UI.title_font())
	trh.add_child(_tr_lbl)
	pv.add_child(trh)
	ph.add_child(pv)
	prof.add_child(ph)
	# keep a long nickname inside the button instead of running under the coins
	ph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prof.pressed.connect(func(): go("profile"))
	h.add_child(prof)
	var coins := UI.pill("coin", "0")
	_coins_lbl = coins.find_child("Value", true, false)
	coins.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(coins)
	var gems := UI.pill("gem", "0")
	_gems_lbl = gems.find_child("Value", true, false)
	gems.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(gems)
	var gear := UI.button("", Color("#f2efe6"), 20, 64)
	gear.custom_minimum_size = Vector2(64, 64)
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gi := UI.Icon.new(); gi.kind = "gear"; gi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gi.offset_left = 8; gi.offset_top = 6; gi.offset_right = -8; gi.offset_bottom = -10
	gear.add_child(gi)
	gear.pressed.connect(func(): go("settings"))
	h.add_child(gear)
	return UI.margin(h, 18, 10, 18, 4)

func _build_navbar() -> MarginContainer:
	var h := UI.hbox(8)
	var labels := {"shop": ["Магазин", "Shop", "coin"], "units": ["Бойцы", "Fighters", "card"], "home": ["Бой", "Battle", "swords"], "quests": ["Задания", "Quests", "check"], "profile": ["Профиль", "Profile", "trophy"]}
	for k in TABS:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = false
		b.custom_minimum_size = Vector2(0, 104 if k == "home" else 96)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.3 if k == "home" else 1.0
		var v := UI.vbox(0)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var ic := UI.Icon.new(); ic.kind = labels[k][2]; ic.custom_minimum_size = Vector2(0, 48)
		v.add_child(ic)
		var l := UI.label(Save.L(labels[k][0], labels[k][1]), 20, UI.INK, UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER)
		l.name = "L"
		v.add_child(l)
		b.add_child(v)
		b.pressed.connect(func(): Sfx.play("tap"); go(k))
		_nav_buttons[k] = b
		h.add_child(b)
	return UI.margin(h, 12, 6, 12, 10)

func _style_nav() -> void:
	for k in _nav_buttons:
		var b: Button = _nav_buttons[k]
		var on: bool = k == current_name
		var s := UI.box(UI.GOLD if on else Color("#fff6e3"), 16, 3, 7 if not on else 3)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, s)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _refresh_bar() -> void:
	_coins_lbl.text = str(int(Save.d.coins))
	_gems_lbl.text = str(int(Save.d.gems))
	_tr_lbl.text = str(int(Save.d.trophies))
	_name_lbl.text = Save.d.name
	_avatar.id = Save.d.avatar
	_avatar.frame = int(Save.d.frame)
	_avatar.queue_redraw()
	if _nav_buttons.has("quests"):
		var n := 0
		for q in Save.d.quests:
			if q.done and not q.claimed: n += 1
		for i in Save.WEEK_CHESTS.size():
			if Save.week_chest_ready(i): n += 1
		UI.badge(_nav_buttons.quests, n)
		UI.badge(_nav_buttons.units, Save.upgradable())

func go(screen: String, arg = null) -> void:
	if current:
		current.queue_free()
		current = null
	for o in _overlays:
		if is_instance_valid(o): o.queue_free()
	_overlays.clear()
	get_tree().paused = false
	if screen in ["home", "quests", "shop"]:
		Save.refresh_daily()
	Frames.purge(1200)
	Sfx.music("battle" if screen == "battle" else "menu")
	var full := screen in ["search", "battle", "result"]
	topbar.visible = not full
	navbar.visible = not full
	_inset()
	var s: Control
	match screen:
		"home": s = HomeScreen.new()
		"shop": s = ShopScreen.new()
		"units": s = UnitsScreen.new()
		"quests": s = QuestsScreen.new()
		"profile": s = ProfileScreen.new()
		"settings": s = SettingsScreen.new()
		"road": s = RoadScreen.new()
		"search": s = SearchScreen.new()
		"battle":
			var b := preload("res://scripts/battle.gd").new()
			b.setup(arg)
			b.finished.connect(func(res, info): _on_match_end(res, info, arg))
			s = b
		"result":
			s = ResultScreen.new()
			s.set("data", arg)
	current_name = screen
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if s.has_method("bind"):
		s.call("bind", self)
	content.add_child(s)
	current = s
	_style_nav()
	_refresh_bar()

func _on_match_end(res: String, info: Dictionary, opponent: Dictionary) -> void:
	var summary := Save.record_match(res, opponent, int(info.rounds), info)
	summary.res = res
	summary.opp = opponent
	summary.info = info
	if res == "win" and summary.get("arena_up", false): Sfx.play("arena")
	else: Sfx.play("win" if res == "win" else ("lose" if res == "loss" else "round_win"))
	go("result", summary)

func toast(text: String, color: Color = UI.CREAM) -> void:
	var l := UI.outlined(text, 40, color)
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.position = Vector2(get_viewport_rect().size.x / 2 - 300, 200)
	l.size = Vector2(600, 80)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_layer.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", 160.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)

## Character portrait in a coloured frame (used for avatars and opponents).
class AvatarView extends Control:
	var id := "golem"
	var frame := 0
	var view: CritterView
	const FRAMES := ["#3aa8ff", "#ff4d6a", "#ffc93c", "#5fd36a", "#b48cff", "#ff8a1f"]
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		view = CritterView.new()
		view.no_ring = true
		add_child(view)
		resized.connect(_lay)
		_lay()
	func _lay() -> void:
		if view == null: return
		view.id = id
		view.r = size.y * 0.42
		view.position = Vector2(size.x * 0.47, size.y * 0.78)
	func _draw() -> void:
		_lay()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(FRAMES[frame % FRAMES.size()])
		sb.border_color = UI.INK
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(int(size.y * 0.22))
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		draw_circle(size * Vector2(0.5, 0.42), size.y * 0.36, Color(1, 1, 1, 0.22))
