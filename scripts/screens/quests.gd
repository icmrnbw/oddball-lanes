class_name QuestsScreen
extends Screen

func build() -> void:
	var c := scroll_column(L("Задания", "Quests"))
	c.add_child(UI.label(L("Новые задания каждый день.", "New quests every day."), 22, UI.BROWN, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER))
	for i in Save.d.quests.size():
		var q: Dictionary = Save.d.quests[i]
		var def := Save.quest_def(q.id)
		var p := UI.panel(Color("#fff6e3") if not q.claimed else Color("#e3f5dc"))
		var h := UI.hbox(12)
		var v := UI.vbox(6)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t := UI.label(def[Save.lang()], 26, UI.INK, UI.title_font())
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(t)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 24)
		bar.max_value = def.goal
		bar.value = q.p
		var f := StyleBoxFlat.new(); f.bg_color = UI.GREEN; f.set_corner_radius_all(8)
		var b := StyleBoxFlat.new(); b.bg_color = Color(0, 0, 0, 0.15); b.set_corner_radius_all(8)
		bar.add_theme_stylebox_override("fill", f); bar.add_theme_stylebox_override("background", b)
		v.add_child(bar)
		var rw := "%d/%d · " % [q.p, def.goal] + reward_text(def)
		v.add_child(UI.label(rw, 20, UI.MUTE, UI.bold_font()))
		h.add_child(v)
		var btn := UI.button(L("Готово", "Done") if q.claimed else L("Забрать", "Claim"), UI.GOLD if q.done and not q.claimed else Color("#d9cfc4"), 24, 72)
		btn.custom_minimum_size = Vector2(150, 72)
		btn.disabled = not q.done or q.claimed
		var idx: int = i
		btn.pressed.connect(func():
			var r := Save.claim_quest(idx)
			if not r.is_empty():
				Sfx.play("coin")
				main.toast(reward_text(r), UI.GOLD)
				main.go("quests"))
		h.add_child(btn)
		p.add_child(h)
		c.add_child(p)
