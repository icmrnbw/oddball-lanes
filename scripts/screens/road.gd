class_name RoadScreen
extends Screen
## League road: arenas and trophy milestones with rewards.

func build() -> void:
	var c := scroll_column(L("Путь лиги", "League road"))
	var best := int(Save.d.best)
	var ri := 0
	# opens at the first reward to claim, or else at the next one ahead
	var focus: Control = null
	for ai in Save.ARENAS.size():
		var ar: Dictionary = Save.ARENAS[ai]
		var av := UI.vbox(4)
		av.add_child(UI.outlined(Save.arena_name(ai), 40, UI.CREAM if best >= ar.min else Color("#c9b9a8")))
		var sub: String = L("от %d кубков", "from %d trophies") % ar.min
		if ar.unlock != "": sub += L(" · боец: ", " · fighter: ") + Battle.unit_name(ar.unlock)
		av.add_child(UI.label(sub, 20, Color("#f3d2b8"), UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER))
		# static pictures here: thirteen live ones would redraw every frame
		c.add_child(ArenaArt.panel(ai, av, 0.35 if best >= ar.min else 0.62, 14, 10, -1.0, false))
		var top: int = Save.ARENAS[ai + 1].min if ai + 1 < Save.ARENAS.size() else 99999
		while ri < Save.ROAD.size() and Save.ROAD[ri].at < top:
			var ms := _milestone(ri)
			c.add_child(ms)
			if focus == null and (Save.road_claimable(ri) or best < int(Save.ROAD[ri].at)): focus = ms
			ri += 1
	if focus != null and keep_scroll == 0: _scroll_to.call_deferred(focus)

func _scroll_to(n: Control) -> void:
	await get_tree().process_frame
	var sc := _scroller()
	if sc and is_instance_valid(n): sc.scroll_vertical = maxi(0, int(n.position.y - sc.size.y * 0.35))

func _milestone(i: int) -> Control:
	var r: Dictionary = Save.ROAD[i]
	var got: bool = Save.d.road.has(i)
	var can := Save.road_claimable(i)
	var p := UI.panel(Color("#e3f5dc") if got else (Color("#fff6e3") if can else Color("#e6dccf")))
	var h := UI.hbox(12)
	h.add_child(UI.pill("trophy", "%d" % r.at))
	var kind := "coin" if r.has("coins") else ("gem" if r.has("gems") else "card")
	var amount: int = r.get("coins", r.get("gems", r.get("cards", 0)))
	var rw := UI.pill(kind, "+%d" % amount)
	rw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(rw)
	var b := UI.button(L("Получено", "Claimed") if got else L("Забрать", "Claim"), UI.GOLD if can else Color("#d9cfc4"), 22, 64)
	b.custom_minimum_size = Vector2(170, 64)
	b.disabled = not can
	b.pressed.connect(func():
		var res := Save.claim_road(i)
		if not res.is_empty():
			Sfx.play("chest")
			main.toast(reward_text(res), UI.GOLD)
			_rebuild())
	h.add_child(b)
	p.add_child(h)
	return p
