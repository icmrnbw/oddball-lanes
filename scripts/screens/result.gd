class_name ResultScreen
extends Screen

var data: Dictionary = {}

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
	var total := UI.label("  → %d" % Save.d.trophies, 40, UI.INK, UI.title_font())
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
	var home := UI.button(L("В меню", "Home"), Color("#f2efe6"), 32, 86)
	home.pressed.connect(func(): main.go("home"))
	v.add_child(home)
	center.add_child(v)
	title.pivot_offset = Vector2(300, 50)
	title.scale = Vector2(0.4, 0.4)
	var tw := create_tween()
	tw.tween_property(title, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
