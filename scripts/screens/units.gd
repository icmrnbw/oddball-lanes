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
	# open fighters first, then the ones still to unlock, each in roster order
	var ids: Array = Critters.IDS.filter(func(i): return Save.d.units[i].unlocked)
	ids.append_array(Critters.IDS.filter(func(i): return not Save.d.units[i].unlocked))
	for id in ids:
		grid.add_child(_card(id))
	if keep_scroll > 0:
		var y := keep_scroll
		keep_scroll = 0
		_restore_scroll.call_deferred(y)

## Scroll offset to come back to after a rebuild (upgrade, unlock).
static var keep_scroll := 0

func _restore_scroll(y: int) -> void:
	await get_tree().process_frame
	var sc := _scroller()
	if sc: sc.scroll_vertical = y

func _rebuild() -> void:
	var sc := _scroller()
	keep_scroll = sc.scroll_vertical if sc else 0
	main.go("units")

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
	_tap_to_open(stage, id)
	v.add_child(stage)
	v.add_child(UI.label(Battle.unit_name(id), 26, UI.INK, UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER))
	var role := UI.label(Battle.unit_role(id), 18, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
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
					_rebuild())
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
				_rebuild())
		v.add_child(buy)
	p.add_child(v)
	return p

## Opens the viewer on a tap, but not when the finger was scrolling the list.
func _tap_to_open(ctl: Control, id: String) -> void:
	var st := {"down": false, "pos": Vector2.ZERO, "scroll": 0}
	ctl.gui_input.connect(func(e: InputEvent):
		if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
		var sc := _scroller()
		if e.pressed:
			st.down = true; st.pos = e.global_position; st.scroll = sc.scroll_vertical if sc else 0
		elif st.down:
			st.down = false
			var moved: bool = e.global_position.distance_to(st.pos) > 16.0 or (sc != null and absi(sc.scroll_vertical - st.scroll) > 4)
			if not moved:
				Sfx.play("tap")
				_open_viewer(id))

func _scroller() -> ScrollContainer:
	for ch in get_children():
		if ch is ScrollContainer: return ch
	return null

# ---------------- fighter viewer ----------------
const ANIM_NAMES := [["idle", "Стойка", "Idle"], ["walk", "Ходьба", "Walk"], ["attack", "Атака", "Attack"],
	["hit", "Получает урон", "Hurt"], ["fuse", "Слияние", "Fuse"], ["death", "Гибель", "Defeat"]]

var _viewer: Control

func _exit_tree() -> void:
	if is_instance_valid(_viewer): _viewer.queue_free()

func _open_viewer(id: String) -> void:
	if is_instance_valid(_viewer): return
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.05, 0.02, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	main.push_overlay(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dim.add_child(sc)
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var safe := DisplayServer.get_display_safe_area()
	var top := 30
	if safe.size.y > 0:
		top = int(30 + safe.position.y * get_viewport_rect().size.y / float(DisplayServer.screen_get_size().y))
	var pnl := UI.panel()
	pnl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(UI.margin(pnl, 22, top, 22, 30))
	(sc.get_child(0) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(12)
	pnl.add_child(UI.margin(v, 20, 18, 20, 22))
	var u: Dictionary = Save.d.units[id]
	v.add_child(UI.label(Battle.unit_name(id), 44, UI.INK, UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label(Battle.unit_role(id), 22, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER))
	# stage with the big live model
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 430)
	var felt := Panel.new()
	var fs := StyleBoxFlat.new(); fs.bg_color = Color(Save.ARENAS[Save.arena_index()].felt); fs.set_corner_radius_all(18)
	felt.add_theme_stylebox_override("panel", fs)
	stage.add_child(felt)
	felt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	felt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var live := LiveCritter.new()
	live.id = id; live.lv = 1; live.r = 96.0
	stage.add_child(live)
	stage.resized.connect(func(): live.position = Vector2(stage.size.x / 2, stage.size.y * 0.6))
	v.add_child(stage)
	# visual level (what fusing in a match does)
	var lv_title := UI.label(L("Вид по уровням в бою (слияние)", "Looks by match level (fusing)"), 20, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(lv_title)
	var lv_row := UI.hbox(10)
	var lv_btns: Array[Button] = []
	var stats := UI.label("", 21, UI.INK, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for k in [1, 2, 3]:
		var b := UI.button(L("Ур. %d", "Lv %d") % k, UI.CREAM, 26, 64)
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("pressed", UI.box(UI.GOLD, 18, 3, 3))
		b.add_theme_stylebox_override("hover_pressed", UI.box(UI.GOLD, 18, 3, 3))
		lv_btns.append(b)
		lv_row.add_child(b)
	var pick_lv := func(k: int):
		live.lv = k
		for i in 3: lv_btns[i].set_pressed_no_signal(i == k - 1)
		stats.text = _stats_text(id, k)
	for i in 3:
		var kk: int = i + 1
		lv_btns[i].pressed.connect(func(): pick_lv.call(kk))
	v.add_child(lv_row)
	# animations
	v.add_child(UI.label(L("Анимации", "Animations"), 20, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var an_btns: Array[Button] = []
	for a in ANIM_NAMES:
		var b := UI.button(L(a[1], a[2]), UI.CREAM, 22, 60)
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("pressed", UI.box(UI.YOU.lightened(0.35), 18, 3, 3))
		b.add_theme_stylebox_override("hover_pressed", UI.box(UI.YOU.lightened(0.35), 18, 3, 3))
		an_btns.append(b)
		grid.add_child(b)
	for i in ANIM_NAMES.size():
		var ii: int = i
		an_btns[i].pressed.connect(func():
			live.set_anim(ANIM_NAMES[ii][0])
			for j in an_btns.size(): an_btns[j].set_pressed_no_signal(j == ii))
	an_btns[0].set_pressed_no_signal(true)
	v.add_child(grid)
	var desc := UI.label(Battle.unit_text(id), 21, UI.BROWN, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)
	v.add_child(stats)
	var note := L("Прокачка: уровень %d из %d", "Upgrade level %d of %d") % [Save.unit_level(id), Save.MAX_LEVEL] if u.unlocked else L("Пока закрыт", "Locked for now")
	v.add_child(UI.label(note, 19, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER))
	var close := UI.button(L("Закрыть", "Close"), UI.GOLD, 30, 76)
	close.pressed.connect(dim.queue_free)
	v.add_child(close)
	pick_lv.call(1)
	Screen.pass_through(sc)
	_viewer = dim
	dim.modulate.a = 0.0
	create_tween().tween_property(dim, "modulate:a", 1.0, 0.15)

func _stats_text(id: String, k: int) -> String:
	var d: Dictionary = Battle.U[id]
	var m: float = Battle.LV[k] * Save.level_mult(Save.unit_level(id))
	var parts := []
	parts.append(L("Здоровье %d", "Health %d") % roundi(d.hp * m))
	if id == "hacker":
		var dm: float = (1.0 + 0.6 * (k - 1)) * Save.level_mult(Save.unit_level(id))
		var dd: Dictionary = Battle.U.drone
		parts.append(L("Дронов: %d (здоровье %d, урон %d)", "Drones: %d (health %d, damage %d)") % [3 if k == 3 else 2, roundi(dd.hp * dm), roundi(dd.dmg * dm)])
		parts.append(L("Новый дрон раз в %.0f с", "New drone every %.0f s") % d.rate)
		parts.append(L("Скорость %d", "Speed %d") % int(d.spd))
		return " · ".join(parts)
	if d.has("heal") and int(d.get("dmg", 0)) == 0:
		parts.append(L("Лечение %d", "Heal %d") % roundi(d.heal * m))
		if d.has("zap"): parts.append(L("Удар кристаллом %d", "Crystal zap %d") % roundi(d.zap * m))
	else:
		parts.append(L("Урон %d", "Damage %d") % roundi(d.dmg * m))
	parts.append(L("Удар раз в %.1f с", "Every %.1f s") % d.rate)
	parts.append(L("Дальность %d", "Range %d") % int(d.range))
	parts.append(L("Не двигается", "Doesn't move") if d.spd == 0 else L("Скорость %d", "Speed %d") % int(d.spd))
	if id == "bees":
		parts.append(L("Бойцов: %d", "Bodies: %d") % (5 if k == 3 else 3))
	return " · ".join(parts)
