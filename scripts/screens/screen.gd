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
