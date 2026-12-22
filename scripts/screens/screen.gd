class_name Screen
extends Control
## Base for menu screens: a scrollable column with a title.

var main
var col: VBoxContainer

func bind(m) -> void:
	main = m

func L(ru: String, en: String) -> String:
	return Save.L(ru, en)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	build()
	for sc in find_children("*", "ScrollContainer", true, false):
		pass_through(sc)
	if keep_scroll > 0:
		var y := keep_scroll
		keep_scroll = 0
		_restore_scroll.call_deferred(y)

## Scroll offset to come back to after a rebuild (a claim, a purchase, an upgrade).
static var keep_scroll := 0

func _restore_scroll(y: int) -> void:
	await get_tree().process_frame
	var sc := _scroller()
	if sc: sc.scroll_vertical = y

## Builds the same screen again at the same scroll position.
func _rebuild() -> void:
	var sc := _scroller()
	keep_scroll = sc.scroll_vertical if sc else 0
	main.go(main.current_name)

func _scroller() -> ScrollContainer:
	for ch in get_children():
		if ch is ScrollContainer: return ch
	return null

## The rules card, over whatever screen is open.
static func show_rules(app) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.2, 0.08, 0.02, 0.6)
	app.push_overlay(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cc := CenterContainer.new()
	dim.add_child(cc)
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UI.panel()
	p.custom_minimum_size = Vector2(640, 0)
	var v := UI.vbox(14)
	v.add_child(UI.title(Save.L("Как играть", "How to play"), 52))
	var lines := [
		Save.L("Вы с соперником по очереди берёте карты из общего набора. Нажми карту, потом линию на своей половине.", "You and the rival take turns picking from the same cards. Tap a card, then a lane on your half."),
		Save.L("Одинаковые бойцы на одной линии сливаются и растут до 3 уровня. На линии помещается 4 бойца.", "The same fighter on the same lane fuses, up to level 3. A lane holds 4 fighters."),
		Save.L("Выиграй 2 линии из 3, чтобы взять раунд. Пустая линия достаётся сопернику без боя.", "Win 2 of 3 lanes to win the round. An empty lane goes to the other side without a fight."),
		Save.L("У каждого 4 сердца. Проигранный раунд отнимает одно, проигрыш на всех трёх линиях — два.", "Each side has 4 hearts. A lost round costs one, losing all three lanes costs two."),
		Save.L("Проигравший выбирает первым, а при отставании на 2 сердца получает лишнюю карту.", "The loser picks first, and gets an extra card when 2 hearts behind."),
		Save.L("Через 20 секунд боя начинается ускорение: урон растёт с каждой секундой.", "After 20 seconds a fight speeds up: damage grows every second."),
	]
	for t in lines:
		var l := UI.label("• " + t, 24, UI.INK, UI.body_font())
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var ok := UI.button(Save.L("Понятно!", "Got it!"))
	ok.pressed.connect(dim.queue_free)
	v.add_child(ok)
	p.add_child(v)
	cc.add_child(p)

## Panels and plain Controls stop the mouse by default, which eats the drag a
## ScrollContainer needs for touch scrolling. Let everything inside pass it on;
## buttons still get their taps.
static func pass_through(root: Node) -> void:
	for ch in root.get_children():
		if ch is Control and not (ch is LineEdit or ch is ScrollContainer):
			if (ch as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
				(ch as Control).mouse_filter = Control.MOUSE_FILTER_PASS
		pass_through(ch)

func build() -> void:
	pass

## Creates a padded scroll column and returns it.
func scroll_column(title_text: String = "") -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	col = UI.vbox(16)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m := UI.margin(col, 20, 8, 20, 24)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(m)
	if title_text != "":
		col.add_child(UI.outlined(title_text, 58))
	return col

func reward_text(r: Dictionary) -> String:
	var parts := []
	var c := int(r.get("coins", 0))
	var g := int(r.get("gems", 0))
	var cards: Dictionary = r.get("cards", {})
	var n := 0
	for k in cards: n += int(cards[k])
	if c > 0: parts.append("+%d %s" % [c, count_word(c, "монета", "монеты", "монет", "coin")])
	if g > 0: parts.append("+%d %s" % [g, count_word(g, "кристалл", "кристалла", "кристаллов", "gem")])
	if n > 0: parts.append("+%d %s" % [n, count_word(n, "карта", "карты", "карт", "card")])
	return ", ".join(parts)

## The noun for a count: 1 монета, 3 монеты, 5 монет; 1 coin, 2 coins.
static func count_word(n: int, one: String, few: String, many: String, en: String) -> String:
	if Save.lang() != "ru": return en if n == 1 else en + "s"
	var a := absi(n) % 100
	if a >= 11 and a <= 14: return many
	match a % 10:
		1: return one
		2, 3, 4: return few
	return many
