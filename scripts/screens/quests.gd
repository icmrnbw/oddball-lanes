class_name QuestsScreen
extends Screen
## Daily quests (one of each kind, swappable) and the weekly chest.

const AV := preload("res://scripts/main.gd")
## Category tag: ru, en, colour.
const CATS := {
	"gen": ["Обычное", "Daily", "#3a8fe0"],
	"unit": ["Боец", "Fighter", "#2f9e48"],
	"hard": ["Испытание", "Challenge", "#e0435f"],
}
const ICONS := {"play3": "swords", "win2": "trophy", "lanes6": "swords", "rounds8": "trophy", "fuse": "up",
	"tricks": "card", "clover": "card", "sauce": "card", "jar": "card", "kills25": "swords", "upgrade": "up",
	"fuse3": "up", "sweep": "trophy", "flawless": "heart", "comeback": "heart", "streak2": "trophy",
	"full4": "swords", "lv3pair": "up", "solo": "swords"}

## Scroll offset to come back to after a claim or a swap rebuilds the screen.
static var keep_scroll := 0

func build() -> void:
	var c := scroll_column(L("Задания", "Quests"))
	var hint := UI.label(L("Каждый день: обычное задание, задание на бойца и испытание. Боец из задания всегда есть среди карт матча и выпадает чаще.",
		"Every day: a daily quest, a fighter quest and a challenge. A quest fighter is always among the match cards and shows up more often."), 20, UI.BROWN, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(hint)
	for i in Save.d.quests.size():
		c.add_child(_quest(i))
	c.add_child(_week())
	if keep_scroll > 0:
		var y := keep_scroll
		keep_scroll = 0
		_restore_scroll.call_deferred(y)

func _quest(i: int) -> Control:
	var q: Dictionary = Save.d.quests[i]
	var def := Save.quest_def(q.id)
	var cat: Array = CATS.get(def.get("cat", "gen"), CATS.gen)
	var goal := int(def.get("goal", 1))
	var p := UI.panel(Color("#e3f5dc") if q.claimed else Color("#fff6e3"))
	var v := UI.vbox(10)
	var top := UI.hbox(14)
	top.add_child(_quest_icon(def, Color(cat[2])))
	var tv := UI.vbox(4)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(_tag(L(cat[0], cat[1]), Color(cat[2])))
	var t := UI.label(Save.quest_text(q), 26, UI.INK, UI.title_font())
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(t)
	top.add_child(tv)
	v.add_child(top)
	var ph := UI.hbox(10)
	var bar := _bar(goal, int(q.p), UI.GREEN)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(bar)
	ph.add_child(UI.label("%d/%d" % [int(q.p), goal], 22, UI.INK, UI.title_font()))
	v.add_child(ph)
	var bh := UI.hbox(8)
	var r := Save.quest_reward(q)
	if int(r.coins) > 0: bh.add_child(_pill("coin", "+%d" % r.coins))
	if int(r.gems) > 0: bh.add_child(_pill("gem", "+%d" % r.gems))
	var cards: Dictionary = r.get("cards", {})
	for id in cards: bh.add_child(_pill("card", "+%d" % cards[id]))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.add_child(gap)
	if q.claimed:
		var ok := UI.Icon.new(); ok.kind = "check"; ok.custom_minimum_size = Vector2(40, 40)
		ok.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bh.add_child(ok)
		var dl := UI.label(L("Готово", "Done"), 24, UI.GREEN.darkened(0.35), UI.title_font())
		dl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bh.add_child(dl)
	elif q.done:
		var btn := UI.button(L("Забрать", "Claim"), UI.GOLD, 24, 64)
		btn.custom_minimum_size = Vector2(160, 64)
		btn.pressed.connect(func():
			var got := Save.claim_quest(i)
			if not got.is_empty():
				Sfx.play("coin")
				main.toast(reward_text(got), UI.GOLD)
				_rebuild())
		bh.add_child(btn)
	else:
		bh.add_child(_swap_button(i))
	v.add_child(bh)
	p.add_child(v)
	return p

## "Swap": free once a day, then a few gems.
func _swap_button(i: int) -> Button:
	var cost := Save.reroll_cost()
	var sw := UI.button("", Color("#f2efe6"), 20, 64)
	sw.custom_minimum_size = Vector2(190 if cost > 0 else 160, 64)
	var sh := UI.hbox(6)
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.add_child(UI.label(L("Заменить", "Swap"), 21, UI.INK, UI.title_font()))
	if cost > 0:
		var gi := UI.Icon.new(); gi.kind = "gem"; gi.custom_minimum_size = Vector2(28, 28)
		gi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sh.add_child(gi)
		sh.add_child(UI.label("%d" % cost, 21, UI.INK, UI.title_font()))
	sw.add_child(sh)
	sh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sw.disabled = not Save.can_reroll(i)
	sw.pressed.connect(func():
		if Save.reroll_quest(i):
			Sfx.play("whoosh")
			_rebuild())
	return sw

## Fighter quests show the fighter; the rest a small icon on the category colour.
func _quest_icon(def: Dictionary, col: Color) -> Control:
	if def.has("unit"):
		var a = AV.AvatarView.new()
		a.id = def.unit
		a.frame = 3
		a.custom_minimum_size = Vector2(88, 88)
		a.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		return a
	var tile := PanelContainer.new()
	var sb := UI.box(col.lightened(0.35), 20, 3, 0)
	sb.content_margin_left = 12; sb.content_margin_right = 12; sb.content_margin_top = 12; sb.content_margin_bottom = 12
	tile.add_theme_stylebox_override("panel", sb)
	tile.custom_minimum_size = Vector2(88, 88)
	tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var ic := UI.Icon.new()
	ic.kind = ICONS.get(def.get("id", ""), "swords")
	ic.col = Color("#ff4d6a")
	tile.add_child(ic)
	return tile

func _tag(text: String, col: Color) -> Control:
	var p := PanelContainer.new()
	var s := UI.box(col, 999, 0, 0)
	s.content_margin_left = 12; s.content_margin_right = 12; s.content_margin_top = 1; s.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.add_child(UI.label(text, 18, Color.WHITE, UI.title_font()))
	return p

func _pill(kind: String, text: String) -> Control:
	var p := UI.pill(kind, text, 22)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p

func _bar(maxv: float, val: float, col: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 24)
	bar.max_value = maxv
	bar.value = val
	var f := StyleBoxFlat.new(); f.bg_color = col; f.set_corner_radius_all(8)
	var b := StyleBoxFlat.new(); b.bg_color = Color(0, 0, 0, 0.15); b.set_corner_radius_all(8)
	bar.add_theme_stylebox_override("fill", f); bar.add_theme_stylebox_override("background", b)
	return bar

# ---------------- weekly chest ----------------
func _week() -> Control:
	var pts := int(Save.d.week_pts)
	var top_at := int(Save.WEEK_CHESTS[Save.WEEK_CHESTS.size() - 1].at)
	var p := UI.panel(Color("#ffe9c2"))
	var v := UI.vbox(10)
	var head := UI.hbox(12)
	var ic := UI.Icon.new(); ic.kind = "chest"; ic.custom_minimum_size = Vector2(72, 72)
	head.add_child(ic)
	var hv := UI.vbox(2)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_child(UI.label(L("Недельный сундук", "Weekly chest"), 30, UI.INK, UI.title_font()))
	hv.add_child(UI.label(L("Очки: %d из %d · новая неделя с понедельника", "Points: %d of %d · resets on Monday") % [pts, top_at], 20, UI.MUTE, UI.bold_font()))
	(hv.get_child(1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(hv)
	v.add_child(head)
	v.add_child(_bar(top_at, mini(pts, top_at), UI.GOLD))
	var row := UI.hbox(10)
	for k in Save.WEEK_CHESTS.size():
		row.add_child(_chest(k))
	v.add_child(row)
	var w: Dictionary = Save.WEEK_PTS
	var note := UI.label(L("Очки за задание: обычное +%d, на бойца +%d, испытание +%d", "Points per quest: daily +%d, fighter +%d, challenge +%d") % [w.gen, w.unit, w.hard], 18, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)
	p.add_child(v)
	return p

func _chest(k: int) -> Control:
	var c: Dictionary = Save.WEEK_CHESTS[k]
	var got: bool = Save.d.week_claimed.has(k)
	var can := Save.week_chest_ready(k)
	var p := UI.panel(Color("#e3f5dc") if got else (Color("#fff6e3") if can else Color("#efe4d4")), 16)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(6)
	var ic := UI.Icon.new(); ic.kind = "chest_open" if got else "chest"; ic.custom_minimum_size = Vector2(0, 60)
	v.add_child(ic)
	v.add_child(UI.label(L("%d очков", "%d pts") % int(c.at), 20, UI.INK, UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER))
	var rv := UI.vbox(4)
	rv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for kind in [["coins", "coin"], ["gems", "gem"], ["cards", "card"]]:
		if c.has(kind[0]):
			var pl := UI.pill(kind[1], "+%d" % int(c[kind[0]]), 20)
			pl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			rv.add_child(pl)
	v.add_child(rv)
	var txt := L("Получено", "Claimed") if got else (L("Забрать", "Claim") if can else L("Ещё %d", "%d more") % (int(c.at) - int(Save.d.week_pts)))
	var b := UI.button(txt, UI.GOLD if can else Color("#d9cfc4"), 20, 56)
	b.disabled = not can
	b.pressed.connect(func():
		var r := Save.claim_week_chest(k)
		if not r.is_empty():
			Sfx.play("chest")
			main.toast(reward_text(r), UI.GOLD)
			_rebuild())
	v.add_child(b)
	p.add_child(v)
	return p

# ---------------- rebuild keeping the scroll ----------------
func _rebuild() -> void:
	var sc := _scroller()
	keep_scroll = sc.scroll_vertical if sc else 0
	main.go("quests")

func _restore_scroll(y: int) -> void:
	await get_tree().process_frame
	var sc := _scroller()
	if sc: sc.scroll_vertical = y

func _scroller() -> ScrollContainer:
	for ch in get_children():
		if ch is ScrollContainer: return ch
	return null
