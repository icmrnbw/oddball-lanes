class_name ShopScreen
extends Screen
## Daily card offers for coins, gem → coin packs, and placeholder real-money packs.

const GEM_PACKS := [{"gems": 20, "coins": 150}, {"gems": 60, "coins": 500}, {"gems": 150, "coins": 1400}]
const IAP := [{"gems": 80, "price": "99 ₽"}, {"gems": 500, "price": "449 ₽"}, {"gems": 1200, "price": "899 ₽"}]

func build() -> void:
	var c := scroll_column(L("Магазин", "Shop"))
	c.add_child(_section(L("Предложения дня", "Daily offers")))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	c.add_child(grid)
	for i in Save.d.shop.size():
		grid.add_child(_offer(i))
	c.add_child(_section(L("Монеты за кристаллы", "Coins for gems")))
	var g2 := GridContainer.new()
	g2.columns = 3
	g2.add_theme_constant_override("h_separation", 12)
	c.add_child(g2)
	for pk in GEM_PACKS:
		var p := UI.panel()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := UI.vbox(8)
		var ic := UI.Icon.new(); ic.kind = "coin"; ic.custom_minimum_size = Vector2(0, 80)
		v.add_child(ic)
		v.add_child(UI.label("%d" % pk.coins, 32, UI.INK, UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER))
		var b := UI.button("%d 💎" % pk.gems if false else L("%d крист.", "%d gems") % pk.gems, UI.GEM, 22, 64)
		b.disabled = int(Save.d.gems) < pk.gems
		var pack: Dictionary = pk
		b.pressed.connect(func():
			if int(Save.d.gems) >= pack.gems:
				Save.add(pack.coins, -pack.gems)
				Save.save_game()
				Sfx.play("coin")
				main.go("shop"))
		v.add_child(b)
		p.add_child(v)
		g2.add_child(p)
	c.add_child(_section(L("Кристаллы", "Gems")))
	var g3 := GridContainer.new()
	g3.columns = 3
	g3.add_theme_constant_override("h_separation", 12)
	c.add_child(g3)
	for pk in IAP:
		var p := UI.panel(Color("#e8f8ff"))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := UI.vbox(8)
		var ic := UI.Icon.new(); ic.kind = "gem"; ic.custom_minimum_size = Vector2(0, 80)
		v.add_child(ic)
		v.add_child(UI.label("%d" % pk.gems, 32, UI.INK, UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER))
		var b := UI.button(pk.price, Color("#d9cfc4"), 22, 64)
		b.disabled = true
		b.tooltip_text = L("Покупки появятся с релизом в Google Play", "Purchases arrive with the Google Play release")
		v.add_child(b)
		p.add_child(v)
		g3.add_child(p)
	var note := UI.label(L("Реальные покупки подключим через Google Play Billing перед релизом.", "Real purchases will use Google Play Billing before release."), 18, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(note)

func _section(t: String) -> Label:
	return UI.label(t, 34, UI.INK, UI.title_font())

func _offer(i: int) -> Control:
	var o: Dictionary = Save.d.shop[i]
	var p := UI.panel(Color("#fff6e3") if not o.bought else Color("#d9cfc4"))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(6)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 120)
	var cv := CritterView.new(); cv.id = o.id; cv.r = 32; cv.no_ring = true; cv.t = i * 2.0
	stage.add_child(cv)
	stage.resized.connect(func(): cv.position = Vector2(stage.size.x / 2, stage.size.y * 0.62))
	v.add_child(stage)
	var nm := UI.label(Battle.unit_name(o.id), 20, UI.INK, UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER)
	nm.clip_text = true
	v.add_child(nm)
	v.add_child(UI.label("%d %s" % [o.cards, count_word(int(o.cards), "карта", "карты", "карт", "card")], 22, UI.MUTE, UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER))
	var locked: bool = not Save.d.units[o.id].unlocked
	var b := UI.button(L("Куплено", "Bought") if o.bought else "%d" % o.price, UI.GOLD, 24, 64)
	b.disabled = o.bought or int(Save.d.coins) < o.price or locked
	if locked and not o.bought: b.text = L("Закрыт", "Locked")
	b.pressed.connect(func():
		if not o.bought and int(Save.d.coins) >= o.price:
			o.bought = true
			Save.d.coins = int(Save.d.coins) - o.price
			Save.d.units[o.id].cards = int(Save.d.units[o.id].cards) + o.cards
			Save.save_game()
			Sfx.play("coin")
			main.go("shop"))
	v.add_child(b)
	p.add_child(v)
	return p
