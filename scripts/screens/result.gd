class_name ResultScreen
extends Screen

var data: Dictionary = {}
var _confetti: Confetti

func build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var v := UI.vbox(18)
	v.custom_minimum_size = Vector2(600, 0)
	var res: String = data.get("res", "draw")
	var head := L("ПОБЕДА!", "VICTORY!") if res == "win" else (L("ПОРАЖЕНИЕ", "DEFEAT") if res == "loss" else L("НИЧЬЯ", "STALEMATE"))
	var col := UI.GOLD if res == "win" else (Color("#ff8a8a") if res == "loss" else UI.CREAM)
	var title := UI.outlined(head, 92, col)
	v.add_child(title)
	var hp: Array = data.get("info", {}).get("hearts", [0, 0])
	v.add_child(UI.label(L("Раундов: %d · Сердца %d : %d", "Rounds: %d · Hearts %d : %d") % [data.get("info", {}).get("rounds", 0), hp[0], hp[1]], 26, UI.BROWN, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER))
	var p := UI.panel()
	var pv := UI.vbox(12)
	var opp: Dictionary = data.get("opp", {})
	pv.add_child(UI.label(L("Соперник: ", "Opponent: ") + str(opp.get("name", "?")), 26, UI.INK, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER))
	var tr_row := UI.hbox(10)
	tr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var ti := UI.Icon.new(); ti.kind = "trophy"; ti.custom_minimum_size = Vector2(56, 56)
	tr_row.add_child(ti)
	var dt: int = data.get("dt", 0)
	var tl := UI.label("%s%d" % ["+" if dt >= 0 else "", dt], 56, UI.GREEN.darkened(0.25) if dt >= 0 else Color("#d1343e"), UI.title_font())
	tr_row.add_child(tl)
	var after := int(Save.d.trophies)
	var total := UI.label("  → %d" % after, 40, UI.INK, UI.title_font())
	tr_row.add_child(total)
	pv.add_child(tr_row)
	var rw := UI.hbox(16)
	rw.alignment = BoxContainer.ALIGNMENT_CENTER
	rw.add_child(UI.pill("coin", "+%d" % data.get("coins", 0), 32))
	var nc := 0
	var cards: Dictionary = data.get("cards", {})
	for k in cards: nc += int(cards[k])
	if nc > 0: rw.add_child(UI.pill("card", "+%d" % nc, 32))
	pv.add_child(rw)
	if nc > 0:
		var names := []
		for k in cards: names.append("%s ×%d" % [Battle.unit_name(k), cards[k]])
		var cl := UI.label(", ".join(names), 20, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pv.add_child(cl)
	p.add_child(pv)
	v.add_child(p)
	if data.get("arena_up", false):
		var av := UI.vbox(0)
		av.alignment = BoxContainer.ALIGNMENT_CENTER
		av.custom_minimum_size = Vector2(0, 110)
		av.add_child(UI.label(L("Новая арена!", "New arena!"), 24, UI.GOLD, UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER))
		var au := UI.outlined(Save.arena_name(int(data.arena)), 42)
		au.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		av.add_child(au)
		v.add_child(ArenaArt.panel(int(data.arena), av, 0.3))
	for u in data.get("new_units", []):
		var row := UI.hbox(10)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		var st := Control.new()
		st.custom_minimum_size = Vector2(120, 130)
		var cv := CritterView.new(); cv.id = u; cv.r = 40; cv.position = Vector2(60, 70)
		st.add_child(cv)
		row.add_child(st)
		row.add_child(UI.outlined(L("Новый боец: ", "New fighter: ") + Battle.unit_name(u), 34, UI.CREAM))
		v.add_child(row)
	var again := UI.button(L("Ещё бой", "Play again"), UI.GOLD, 40, 110)
	again.pressed.connect(func(): main.go("search"))
	v.add_child(again)
	var row2 := UI.hbox(12)
	var home := UI.button(L("В меню", "Home"), Color("#f2efe6"), 30, 86)
	home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home.pressed.connect(func(): main.go("home"))
	row2.add_child(home)
	var ups := Save.upgradable()
	if ups > 0:
		var up := UI.button(L("Улучшить", "Upgrade"), UI.GREEN, 30, 86)
		up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		up.pressed.connect(func(): main.go("units"))
		UI.badge(up, ups)
		row2.add_child(up)
	v.add_child(row2)
	center.add_child(v)
	title.pivot_offset = Vector2(300, 50)
	title.scale = Vector2(0.4, 0.4)
	var tw := create_tween()
	tw.tween_property(title, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# trophies count up (or down) to the new total
	if dt != 0:
		total.text = "  → %d" % (after - dt)
		tw.tween_method(func(x: float): total.text = "  → %d" % roundi(x), float(after - dt), float(after), 0.7)
	if res == "win":
		_confetti = Confetti.new()
		add_child(_confetti)
		_confetti.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

## Paper confetti falling over a won match for a few seconds.
class Confetti extends Control:
	const COLS := ["#ffc93c", "#3aa8ff", "#ff4d6a", "#5fd36a", "#b48cff", "#fff6e3"]
	var bits: Array = []
	var _t := 0.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in 90:
			bits.append({"x": randf(), "y": -randf() * 0.9, "v": randf_range(0.28, 0.5), "a": randf() * TAU, "s": randf_range(8, 16), "c": Color(COLS[i % COLS.size()])})
	func _process(d: float) -> void:
		_t += d
		if _t > 5.0:
			queue_free()
			return
		queue_redraw()
	func _draw() -> void:
		for b in bits:
			var y: float = b.y + b.v * _t
			if y < -0.05 or y > 1.05: continue
			draw_set_transform(Vector2((b.x + sin(_t * 2.0 + b.a) * 0.03) * size.x, y * size.y), b.a + _t * 3.0, Vector2(1.0, 0.35 + 0.65 * absf(sin(_t * 5.0 + b.a))))
			draw_rect(Rect2(-b.s / 2.0, -b.s / 2.0, b.s, b.s), Color(b.c, clampf(5.0 - _t, 0.0, 1.0)))
		draw_set_transform(Vector2.ZERO)
