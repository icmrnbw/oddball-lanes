class_name SettingsScreen
extends Screen

func build() -> void:
	var c := scroll_column(L("Настройки", "Settings"))
	var p := UI.panel()
	var v := UI.vbox(14)
	v.add_child(_toggle(L("Звуки", "Sound effects"), "sfx"))
	v.add_child(_toggle(L("Музыка", "Music"), "music"))
	v.add_child(_toggle(L("Вибрация", "Vibration"), "haptics"))
	var sp := UI.hbox(10)
	var sl := UI.label(L("Скорость боя", "Battle speed"), 28, UI.INK, UI.title_font())
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.add_child(sl)
	for s in [1, 2]:
		var b := UI.button("%dx" % s, UI.GOLD if int(Save.setting("speed")) == s else Color("#f2efe6"), 26, 64)
		b.custom_minimum_size = Vector2(100, 64)
		var val: int = s
		b.pressed.connect(func(): Save.set_setting("speed", val); main.go("settings"))
		sp.add_child(b)
	v.add_child(sp)
	var lg := UI.hbox(10)
	var ll := UI.label(L("Язык", "Language"), 28, UI.INK, UI.title_font())
	ll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lg.add_child(ll)
	for pair in [["ru", "Русский"], ["en", "English"]]:
		var b := UI.button(pair[1], UI.GOLD if Save.lang() == pair[0] else Color("#f2efe6"), 24, 64)
		var code: String = pair[0]
		b.pressed.connect(func():
			Save.set_setting("lang", code)
			get_tree().reload_current_scene())
		lg.add_child(b)
	v.add_child(lg)
	p.add_child(v)
	c.add_child(p)
	var how := UI.button(L("Как играть", "How to play"), Color("#f2efe6"))
	how.pressed.connect(func(): show_rules(main))
	c.add_child(how)
	var back := UI.button(L("Назад", "Back"), Color("#f2efe6"))
	back.pressed.connect(func(): main.go("home"))
	c.add_child(back)
	c.add_child(UI.spacer(30, false))
	var reset := UI.button(L("Сбросить прогресс", "Reset progress"), Color("#ff8a8a"), 26, 72)
	var armed := [false]
	reset.pressed.connect(func():
		if not armed[0]:
			armed[0] = true
			reset.text = L("Точно? Нажми ещё раз", "Sure? Tap again")
			return
		Save.reset()
		get_tree().reload_current_scene())
	c.add_child(reset)
	var ver := UI.label("Oddball Lanes v%s" % ProjectSettings.get_setting("application/config/version"), 18, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
	# tester shortcut: seven taps on the version open every fighter
	ver.mouse_filter = Control.MOUSE_FILTER_STOP
	var taps := [0]
	ver.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			taps[0] += 1
			if taps[0] == 7:
				for id in Critters.IDS: Save.d.units[id].unlocked = true
				Save.save_game()
				Sfx.play("fuse")
				main.toast(L("Тестовый режим: открыты все бойцы", "Test mode: every fighter unlocked"), UI.GOLD))
	c.add_child(ver)

func _toggle(text: String, key: String) -> Control:
	var h := UI.hbox(10)
	var l := UI.label(text, 28, UI.INK, UI.title_font())
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var on: bool = Save.setting(key)
	var b := UI.button(L("Вкл", "On") if on else L("Выкл", "Off"), UI.GREEN if on else Color("#d9cfc4"), 26, 64)
	b.custom_minimum_size = Vector2(140, 64)
	b.pressed.connect(func(): Save.set_setting(key, not on); main.go("settings"))
	h.add_child(b)
	return h
