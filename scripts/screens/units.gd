class_name UnitsScreen
extends Screen
## Collection: every fighter with level, cards and upgrade / unlock buttons.

func build() -> void:
	var c := scroll_column(L("Бойцы", "Fighters"))
	c.add_child(UI.label(L("Карты падают за победы, из подарков и магазина. Прокачка даёт +8% здоровья и урона за уровень.", "Cards drop from wins, gifts and the shop. Each level adds +8% health and damage."), 20, UI.BROWN, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER))
	(c.get_child(c.get_child_count() - 1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	c.add_child(grid)
	for id in Critters.IDS:
		grid.add_child(_card(id))

func _card(id: String) -> Control:
	var u: Dictionary = Save.d.units[id]
	var p := UI.panel(Color("#fff6e3") if u.unlocked else Color("#d9cfc4"))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(6)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 170)
	var felt := Panel.new()
	var fs := StyleBoxFlat.new(); fs.bg_color = Color("#7a4329"); fs.set_corner_radius_all(14)
	felt.add_theme_stylebox_override("panel", fs)
	felt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.add_child(felt)
	var cv := CritterView.new()
	cv.id = id; cv.lv = 1; cv.r = 40
	cv.t = randf() * 5
	stage.add_child(cv)
	stage.resized.connect(func(): cv.position = Vector2(stage.size.x / 2, stage.size.y * 0.58))
	if not u.unlocked:
		cv.modulate = Color(0.25, 0.22, 0.3, 1)
		var lk := UI.Icon.new(); lk.kind = "lock"; lk.custom_minimum_size = Vector2(60, 60)
		lk.position = Vector2(8, 8)
		stage.add_child(lk)
	v.add_child(stage)
	v.add_child(UI.label(Battle.unit_name(id), 26, UI.INK, UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER))
	var role := UI.label(Critters.ROLE[id] if Save.lang() == "ru" else _role_en(id), 18, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(role)
	if u.unlocked:
		var lvl := Save.unit_level(id)
		v.add_child(UI.label(L("Уровень %d", "Level %d") % lvl, 24, UI.INK, UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER))
		var cost := Save.upgrade_cost(id)
		if cost.is_empty():
			v.add_child(UI.label(L("Максимум", "Max level"), 20, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER))
		else:
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(0, 22)
			bar.max_value = cost.cards
			bar.value = mini(int(u.cards), cost.cards)
			var f := StyleBoxFlat.new(); f.bg_color = UI.GREEN; f.set_corner_radius_all(8)
			var b := StyleBoxFlat.new(); b.bg_color = Color(0, 0, 0, 0.15); b.set_corner_radius_all(8)
			bar.add_theme_stylebox_override("fill", f); bar.add_theme_stylebox_override("background", b)
			v.add_child(bar)
			v.add_child(UI.label(L("Карты %d/%d", "Cards %d/%d") % [u.cards, cost.cards], 18, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER))
			var up := UI.button(L("Улучшить · %d", "Upgrade · %d") % cost.coins, UI.GREEN, 24, 70)
			up.disabled = not Save.can_upgrade(id)
			up.pressed.connect(func():
				if Save.upgrade(id):
					Sfx.play("fuse")
					main.toast(Battle.unit_name(id) + L(" — уровень %d!", " — level %d!") % Save.unit_level(id), UI.GOLD)
					main.go("units"))
			v.add_child(up)
	else:
		var where := ""
		for i in Save.ARENAS.size():
			if Save.ARENAS[i].unlock == id: where = L("Откроется на арене «%s» (%d)", "Unlocks at %s (%d)") % [Save.arena_name(i), Save.ARENAS[i].min]
		var wl := UI.label(where, 18, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(wl)
		var buy := UI.button(L("Открыть · %d", "Unlock · %d") % Save.UNLOCK_GEMS, UI.GEM, 24, 70)
		buy.disabled = int(Save.d.gems) < Save.UNLOCK_GEMS
		buy.pressed.connect(func():
			if int(Save.d.gems) >= Save.UNLOCK_GEMS:
				Save.add(0, -Save.UNLOCK_GEMS)
				Save.unlock(id)
				Sfx.play("fuse")
				main.toast(L("Новый боец: ", "New fighter: ") + Battle.unit_name(id), UI.GOLD)
				main.go("units"))
		v.add_child(buy)
	p.add_child(v)
	return p

func _role_en(id: String) -> String:
	return {"golem": "Shield tank", "frog": "Fast fighter", "owl": "Sniper", "tort": "Area artillery", "witch": "Healer", "bees": "Swarm", "cactus": "Lane anchor", "moth": "Curses"}[id]
