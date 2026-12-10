class_name HomeScreen
extends Screen

func build() -> void:
	var c := scroll_column()
	var ai := Save.arena_index()
	var ar: Dictionary = Save.ARENAS[ai]
	# arena card
	var v := UI.vbox(6)
	v.add_child(UI.label(L("Арена %d", "Arena %d") % (ai + 1), 24, Color("#f3d2b8"), UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER))
	var an := Save.arena_name(ai)
	v.add_child(UI.outlined(an, 54 if an.length() <= 18 else 44))
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 260)
	v.add_child(stage)
	var ids := Save.unlocked()
	ids.shuffle()
	var views := []
	for i in mini(3, ids.size()):
		var cv := CritterView.new()
		cv.id = ids[i]
		cv.lv = [2, 3, 1][i]
		cv.r = [44.0, 52.0, 44.0][i]
		cv.side = "b" if i == 2 else "p"
		cv.t = i * 1.7
		stage.add_child(cv)
		views.append(cv)
	stage.resized.connect(func():
		for i in views.size():
			views[i].position = Vector2(stage.size.x * [0.2, 0.5, 0.8][i], stage.size.y * [0.62, 0.55, 0.62][i]))
	# progress to next arena
	var nxt := ai + 1
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 30)
	var fill := StyleBoxFlat.new(); fill.bg_color = UI.GOLD; fill.set_corner_radius_all(10)
	var back := StyleBoxFlat.new(); back.bg_color = Color(0, 0, 0, 0.35); back.set_corner_radius_all(10); back.border_color = UI.INK; back.set_border_width_all(2)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	if nxt < Save.ARENAS.size():
		bar.min_value = ar.min
		bar.max_value = Save.ARENAS[nxt].min
		bar.value = Save.d.trophies
		v.add_child(bar)
		var unlock: String = Save.ARENAS[nxt].unlock
		var t := L("%d / %d кубков до арены «%s»", "%d / %d trophies to %s") % [Save.d.trophies, Save.ARENAS[nxt].min, Save.arena_name(nxt)]
		if unlock != "": t += L(" · откроет: ", " · unlocks: ") + Battle.unit_name(unlock)
		var tl := UI.label(t, 20, UI.CREAM, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(tl)
	else:
		v.add_child(UI.label(L("Высшая арена!", "Top arena!"), 22, UI.CREAM, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER))
	c.add_child(ArenaArt.panel(ai, v, 0.12, 14, 10, 0.5))
	# play
	var play := UI.button(L("В БОЙ!", "BATTLE!"), UI.GOLD, 54, 130)
	play.pressed.connect(func(): main.go("search"))
	c.add_child(play)
	var row := UI.hbox(12)
	var road := UI.button(L("Путь лиги", "League road"), Color("#f2efe6"), 26, 84)
	road.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var claim := 0
	for i in Save.ROAD.size():
		if Save.road_claimable(i): claim += 1
	if claim > 0: road.text += " (%d)" % claim
	road.pressed.connect(func(): main.go("road"))
	row.add_child(road)
	var gift := UI.button(L("Подарок", "Gift") if Save.gift_ready() else L("Завтра", "Tomorrow"), Color("#ff8aa4") if Save.gift_ready() else Color("#d9cfc4"), 26, 84)
	gift.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gift.disabled = not Save.gift_ready()
	gift.pressed.connect(func():
		var r := Save.claim_gift()
		if not r.is_empty():
			Sfx.play("coin")
			main.toast(L("Подарок: ", "Gift: ") + reward_text(r), UI.GOLD)
			main.go("home"))
	row.add_child(gift)
	c.add_child(row)
	# quests preview
	var qp := UI.panel()
	var qv := UI.vbox(8)
	qv.add_child(UI.label(L("Задания дня", "Daily quests"), 30, UI.INK, UI.title_font()))
	for q in Save.d.quests:
		var def := Save.quest_def(q.id)
		var line := UI.hbox(10)
		var dot := ColorRect.new()
		dot.color = Color(QuestsScreen.CATS.get(def.get("cat", "gen"), QuestsScreen.CATS.gen)[2])
		dot.custom_minimum_size = Vector2(8, 26)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(dot)
		var name_l := UI.label(Save.quest_text(q), 22, UI.INK, UI.bold_font())
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(name_l)
		var st := "✓" if q.claimed else "%d/%d" % [int(q.p), int(def.get("goal", 1))]
		line.add_child(UI.label(st, 22, UI.GREEN.darkened(0.3) if q.done else UI.MUTE, UI.title_font()))
		qv.add_child(line)
	var wk := UI.hbox(10)
	var chest := UI.Icon.new(); chest.kind = "chest"; chest.custom_minimum_size = Vector2(40, 40)
	wk.add_child(chest)
	var top_at := int(Save.WEEK_CHESTS[Save.WEEK_CHESTS.size() - 1].at)
	var ready := 0
	for i in Save.WEEK_CHESTS.size():
		if Save.week_chest_ready(i): ready += 1
	var wl := UI.label(L("Недельный сундук: %d/%d очков", "Weekly chest: %d/%d points") % [mini(int(Save.d.week_pts), top_at), top_at] + (L(" · можно открыть!", " · ready to open!") if ready > 0 else ""), 20, UI.MUTE, UI.bold_font())
	wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wk.add_child(wl)
	qv.add_child(wk)
	qp.add_child(qv)
	c.add_child(qp)
	# stats strip
	var s: Dictionary = Save.d.stats
	c.add_child(UI.label(L("Матчей: %d · Побед: %d · Рекорд: %d кубков", "Games: %d · Wins: %d · Best: %d trophies") % [s.games, s.wins, Save.d.best], 20, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER))
	if Save.d.tutorial:
		_rules()

var _rules_dim: Control

## Android back closes the rules card first.
func on_back() -> bool:
	if is_instance_valid(_rules_dim):
		Save.d.tutorial = false
		Save.save_game()
		_rules_dim.queue_free()
		return true
	return false

func _rules() -> void:
	var dim := ColorRect.new()
	_rules_dim = dim
	dim.color = Color(0.2, 0.08, 0.02, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)
	var p := UI.panel()
	p.custom_minimum_size = Vector2(620, 0)
	var v := UI.vbox(12)
	v.add_child(UI.title("Oddball Lanes", 60))
	var lines := [
		L("Вы с соперником по очереди берёте карты из общего набора.", "You and the rival take turns picking from the same cards."),
		L("Нажми карту, потом линию на своей половине. Одинаковые бойцы в одной линии сливаются и растут в уровне.", "Tap a card, then a lane on your half. The same fighter in the same lane fuses and levels up."),
		L("Выиграй 2 линии из 3, чтобы взять раунд. Пустая линия — бесплатная победа сопернику.", "Win 2 of 3 lanes to win the round. An empty lane is a free win for the other side."),
		L("У каждого 4 сердца. Победа всухую снимает 2. Проигравший выбирает первым.", "Each side has 4 hearts. A sweep costs 2. The loser picks first next round."),
	]
	for t in lines:
		var l := UI.label("• " + t, 24, UI.INK, UI.body_font())
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var ok := UI.button(L("Понятно!", "Got it!"))
	ok.pressed.connect(func():
		Save.d.tutorial = false
		Save.save_game()
		dim.queue_free())
	v.add_child(ok)
	p.add_child(v)
	cc.add_child(p)
