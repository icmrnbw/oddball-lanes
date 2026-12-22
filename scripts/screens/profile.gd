class_name ProfileScreen
extends Screen

const AV := preload("res://scripts/main.gd")

func build() -> void:
	var c := scroll_column(L("Профиль", "Profile"))
	var top := UI.panel()
	var h := UI.hbox(16)
	var av = AV.AvatarView.new()
	av.id = Save.d.avatar; av.frame = int(Save.d.frame)
	av.custom_minimum_size = Vector2(170, 170)
	h.add_child(av)
	var v := UI.vbox(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UI.label(L("Ник", "Nickname"), 20, UI.MUTE, UI.bold_font()))
	var name_edit := LineEdit.new()
	name_edit.text = Save.d.name
	name_edit.max_length = 16
	name_edit.custom_minimum_size = Vector2(0, 64)
	name_edit.text_submitted.connect(func(t): _set_name(t))
	name_edit.focus_exited.connect(func(): _set_name(name_edit.text))
	v.add_child(name_edit)
	var ai := Save.arena_index()
	v.add_child(UI.label(L("Арена: ", "Arena: ") + Save.arena_name(ai), 22, UI.INK, UI.bold_font()))
	var tr := UI.hbox(6)
	tr.add_child(UI.pill("trophy", "%d" % Save.d.trophies))
	tr.add_child(UI.label(L("  рекорд %d", "  best %d") % Save.d.best, 22, UI.MUTE, UI.bold_font()))
	v.add_child(tr)
	h.add_child(v)
	top.add_child(h)
	c.add_child(top)
	# avatar choice
	c.add_child(UI.label(L("Аватар", "Avatar"), 30, UI.INK, UI.title_font()))
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	for id in Critters.IDS:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 120)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var a = AV.AvatarView.new()
		a.id = id
		a.frame = int(Save.d.frame) if id == Save.d.avatar else 5
		a.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		a.offset_left = 4; a.offset_right = -4; a.offset_top = 4; a.offset_bottom = -4
		b.add_child(a)
		var locked: bool = not Save.d.units[id].unlocked
		if locked: a.modulate = Color(0.4, 0.4, 0.45)
		b.disabled = locked
		var pick: String = id
		b.pressed.connect(func():
			Save.d.avatar = pick
			Save.save_game()
			_rebuild())
		g.add_child(b)
	c.add_child(g)
	var fr := UI.hbox(10)
	fr.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in AV.AvatarView.FRAMES.size():
		var b := UI.button("", Color(AV.AvatarView.FRAMES[i]), 20, 64)
		b.custom_minimum_size = Vector2(70, 64)
		if i == int(Save.d.frame): b.text = "✓"
		var k := i
		b.pressed.connect(func():
			Save.d.frame = k
			Save.save_game()
			_rebuild())
		fr.add_child(b)
	c.add_child(fr)
	# stats
	c.add_child(UI.label(L("Статистика", "Stats"), 30, UI.INK, UI.title_font()))
	var s: Dictionary = Save.d.stats
	var sp := UI.panel()
	var sg := GridContainer.new()
	sg.columns = 2
	sg.add_theme_constant_override("h_separation", 20)
	var games := maxi(1, int(s.games))
	var rows := [
		[L("Матчей", "Games"), s.games], [L("Побед", "Wins"), s.wins], [L("Поражений", "Losses"), s.losses], [L("Ничьих", "Draws"), s.draws],
		[L("Процент побед", "Win rate"), "%d%%" % round(100.0 * s.wins / games)], [L("Раундов всухую", "Sweeps"), s.sweeps],
		[L("Побеждено бойцов", "Fighters defeated"), s.kills], [L("Выиграно линий", "Lanes won"), s.lanes], [L("Слияний", "Fuses"), s.fuses],
	]
	for r in rows:
		var rl := UI.label(str(r[0]), 22, UI.MUTE, UI.bold_font())
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sg.add_child(rl)
		var val = r[1]
		sg.add_child(UI.label(str(int(val)) if (val is float or val is int) else str(val), 24, UI.INK, UI.title_font()))
	sp.add_child(sg)
	c.add_child(sp)
	# history
	c.add_child(UI.label(L("История матчей", "Match history"), 30, UI.INK, UI.title_font()))
	if Save.d.history.is_empty():
		c.add_child(UI.label(L("Пока пусто. Сыграй первый бой!", "Nothing yet. Play your first battle!"), 22, UI.MUTE, UI.bold_font()))
	for m in Save.d.history:
		var hp := UI.panel(Color("#e3f5dc") if m.res == "win" else (Color("#fbe0e0") if m.res == "loss" else Color("#fff6e3")))
		var hh := UI.hbox(10)
		var res_t := L("Победа", "Win") if m.res == "win" else (L("Поражение", "Loss") if m.res == "loss" else L("Ничья", "Draw"))
		var l := UI.label(res_t, 24, UI.INK, UI.title_font())
		l.custom_minimum_size = Vector2(150, 0)
		hh.add_child(l)
		var mid := UI.label(L("против ", "vs ") + str(m.opp) + " (%d)" % int(m.opp_tr), 20, UI.BROWN, UI.bold_font())
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid.clip_text = true
		hh.add_child(mid)
		var dt := int(m.dt)
		hh.add_child(UI.label("%s%d" % ["+" if dt >= 0 else "", dt], 24, UI.GREEN.darkened(0.3) if dt >= 0 else Color("#d1343e"), UI.title_font()))
		hp.add_child(hh)
		c.add_child(hp)

func _set_name(t: String) -> void:
	t = t.strip_edges()
	if t.length() < 2 or t == Save.d.name: return
	Save.d.name = t
	Save.save_game()
