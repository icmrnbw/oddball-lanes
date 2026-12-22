class_name Battle
extends Control
## The match: snake draft from a shared pool, three lanes, auto-battle.
## Ported from the HTML prototype (index.html) with the same rules, roles and
## juice (hitstop, screen shake, dust, sparks), plus upgrade levels and bots.

signal finished(result: String, info: Dictionary)

const C_INK := Color("#1d1a2b")
const C_YOU := Color("#3aa8ff")
const C_RIV := Color("#ff4d6a")
const C_GOLD := Color("#ffc93c")
const C_CREAM := Color("#fff6e3")

const U := {
	"golem": {"hp": 280, "dmg": 14, "rate": 1.1, "range": 20, "spd": 26, "size": 1.3, "perk": "scald"},
	"frog": {"hp": 115, "dmg": 19, "rate": 0.55, "range": 18, "spd": 62, "size": 1.0, "perk": "steal"},
	"owl": {"hp": 70, "dmg": 26, "rate": 1.6, "range": 160, "spd": 24, "size": 1.0, "perk": "pierce"},
	"tort": {"hp": 150, "dmg": 20, "rate": 2.0, "range": 150, "splash": 38, "spd": 14, "size": 1.2, "perk": "wide"},
	"witch": {"hp": 130, "heal": 40, "zap": 15, "rate": 1.25, "range": 115, "spd": 26, "size": 1.0, "perk": "heal2"},
	"bees": {"hp": 150, "dmg": 23, "rate": 0.7, "range": 14, "spd": 78, "size": 0.72, "perk": "five"},
	"cactus": {"hp": 300, "dmg": 30, "rate": 1.0, "range": 32, "spd": 10, "size": 1.15, "perk": "scald"},
	"moth": {"hp": 100, "dmg": 10, "rate": 1.0, "range": 100, "spd": 34, "size": 1.0, "perk": "curse2"},
	"courier": {"hp": 125, "dmg": 17, "rate": 0.6, "range": 18, "spd": 70, "size": 0.95, "perk": "leap"},
	"biker": {"hp": 210, "dmg": 21, "rate": 1.4, "range": 22, "spd": 34, "size": 1.25, "perk": "charge"},
	"hacker": {"hp": 85, "dmg": 0, "rate": 4.0, "range": 140, "spd": 22, "size": 1.0, "perk": "drones"},
	"coach": {"hp": 150, "dmg": 11, "rate": 1.3, "range": 130, "spd": 26, "size": 1.1, "perk": "haste"},
	"paparazzi": {"hp": 90, "dmg": 13, "rate": 1.5, "range": 175, "spd": 26, "size": 1.0, "perk": "stun"},
	"lineman": {"hp": 120, "dmg": 14, "rate": 1.3, "range": 120, "spd": 26, "size": 1.05, "perk": "chain"},
	"pyro": {"hp": 130, "dmg": 18, "rate": 1.6, "range": 105, "splash": 30, "spd": 22, "size": 1.05, "perk": "boom"},
	# summoned by the hacker, never a card
	"drone": {"hp": 36, "dmg": 7, "rate": 0.8, "range": 70, "spd": 64, "size": 0.55, "perk": ""},
}
const TXT := {
	"golem": ["Танк со щитом. На 3 ур. бьёт током атакующих.", "Shield tank. Lv3 shocks attackers."],
	"frog": ["Мечник на роликах. На 3 ур. лечится ударами.", "Skating swordsman. Lv3 heals as it hits."],
	"owl": ["Снайпер. На 3 ур. пробивает двоих.", "Back-row sniper. Lv3 pierces two."],
	"tort": ["Бьёт звуком по площади. На 3 ур. шире.", "Sound blast hits an area. Lv3 louder, wider."],
	"witch": ["Лечит самого слабого. Если все целы, бьёт.", "Heals the weakest. Zaps if all are healthy."],
	"bees": ["Трое зомби. На 3 ур. их пятеро.", "Three zombies. Lv3 is five."],
	"cactus": ["Медленно ползёт. Бьёт тех, кто рядом.", "Crawls forward slowly. Punches what comes close."],
	"moth": ["Слизь замедляет атаки. На 3 ур. бьёт двоих.", "Goo slows attacks. Lv3 hits two."],
	"courier": ["Прыгает в тыл. На 3 ур. прыгает снова.", "Leaps at the farthest foe. Lv3 leaps again."],
	"biker": ["Разгон: первый удар ×2 и отбрасывает.", "Charges: first hit ×2 and knocks back."],
	"hacker": ["Сам не бьёт, запускает дронов.", "Doesn't fight, launches drones."],
	"coach": ["Мячи и свисток: линия бьёт на 20% чаще.", "Dodgeballs; whistle: lane attacks 20% faster."],
	"paparazzi": ["Вспышка оглушает. На 3 ур. — всех рядом.", "Flash stuns. Lv3 stuns everyone nearby."],
	"lineman": ["Молния бьёт ещё одного. На 3 ур. — двоих.", "Lightning jumps to one more. Lv3: two."],
	"pyro": ["Петарды по площади. Взрывается при гибели.", "Firecrackers hit an area. Explodes when downed."],
	"drone": ["Дрон хакера.", "The hacker's drone."],
}
const NAME_EN := {"golem": "Riot Cop", "frog": "Ronin-2000", "owl": "Wasteland Gunner", "tort": "Amp Punk", "witch": "Crystal Guru", "bees": "Zombie Bullies", "cactus": "Vending Bot", "moth": "Mad Scientist",
	"courier": "Parkour Courier", "biker": "Biker", "hacker": "Hacker", "coach": "Gym Coach", "paparazzi": "Paparazzo", "lineman": "Lineman", "pyro": "Fireworks Gramps", "drone": "Drone"}
const ROLE_EN := {"golem": "Shield tank", "frog": "Fast fighter", "owl": "Sniper", "tort": "Area artillery", "witch": "Healer", "bees": "Swarm", "cactus": "Lane anchor", "moth": "Curses",
	"courier": "Backline diver", "biker": "Battering ram", "hacker": "Drone summoner", "coach": "Support", "paparazzi": "Stunner", "lineman": "Chain lightning", "pyro": "Demolition", "drone": "Summon"}
const T := {
	"clover": {"own": true, "ru": "Клевер", "en": "Lucky Clover", "tru": "Щит линии: +45% здоровья.", "ten": "Shield your lane: +45% HP."},
	"sauce": {"own": true, "ru": "Острый соус", "en": "Hot Sauce", "tru": "Твоя линия бьёт на 50% быстрее.", "ten": "Your lane attacks 50% faster."},
	"jar": {"own": false, "ru": "Банка молний", "en": "Thunder Jar", "tru": "Сильнейший враг на линии теряет уровень.", "ten": "Rival's best in a lane drops a level; Lv1 vanishes."},
}
const LV := [0.0, 1.0, 2.2, 5.0]
const ROW := {"bees": 0, "frog": 0, "golem": 0, "cactus": 0, "courier": 0, "biker": 0, "owl": 1, "coach": 1, "lineman": 1, "pyro": 1, "drone": 1,
	"tort": 2, "witch": 2, "moth": 2, "paparazzi": 2, "hacker": 2}
const KEEP := {"owl": 150, "tort": 115, "moth": 85, "witch": 70, "paparazzi": 130, "lineman": 90, "coach": 100, "hacker": 140, "pyro": 75, "drone": 45}
## Fighters per match: with 15 unlocked, a random 8 keep fusing as frequent as before.
const ROSTER_SIZE := 8
## Sudden rush: from RUSH_T seconds into a fight damage grows by RUSH_RATE
## per second (x3 at the 30 s timeout), so stalled lanes end before the timer.
const RUSH_T := 20.0
const RUSH_RATE := 0.2
const LEAP_T := 0.55

static func unit_name(id: String) -> String:
	return Critters.NAME[id] if Save.lang() == "ru" else NAME_EN[id]

static func unit_role(id: String) -> String:
	return Critters.ROLE[id] if Save.lang() == "ru" else ROLE_EN[id]

static func unit_text(id: String) -> String:
	return TXT[id][0] if Save.lang() == "ru" else TXT[id][1]

static func trick_name(id: String) -> String:
	return T[id][Save.lang()]

static func trick_text(id: String) -> String:
	return T[id]["tru" if Save.lang() == "ru" else "ten"]

var opp: Dictionary = {}
var G: Dictionary = {}
var W := 360.0
var H := 560.0
var S := 1.0
var _gen := 0
var _acc := 0.0
var _time := 0.0

# nodes
var board_wrap: Control
var world: Node2D
var under_fx: FxLayer
var units_layer: Node2D
var over_fx: FxLayer
var board_bg: BoardBg
var floor_node: ArenaFloor
var arena := 0
var banner: VBoxContainer
var banner_title: Label
var banner_sub: Label
var prompt_lbl: Label
var speed_btn: Button
var pool_grid: GridContainer
var lane_panel: LanePanel
var card_h := 150.0
var hud_round: Label
var hud_phase: Label
var hearts_p: HBoxContainer
var hearts_b: HBoxContainer
var pause_layer: Control
var plan_views: Array = []
## First match: short tips over the board (see _tip()).
var tips := false
var tip_box: PanelContainer
var tip_lbl: Label
var tip_arrow: TipArrow
var _picks := 0

func rnd(a: float, b: float) -> float:
	return a + randf() * (b - a)

func L(ru: String, en: String) -> String:
	return Save.L(ru, en)

# ======================================================================
# setup
# ======================================================================
func setup(opponent: Dictionary) -> void:
	opp = opponent

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tips = Save.d.tutorial == true
	_build_ui()
	if tips: _build_tips()
	await get_tree().process_frame
	new_game()

func _build_ui() -> void:
	var root := UI.vbox(10)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UI.margin(root, 16, 16, 16, 16))
	(root.get_parent() as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# HUD
	var hud := UI.hbox(8)
	var left := UI.vbox(2)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var my_name := UI.label(Save.d.name, 26, Color("#1557b8"), UI.title_font())
	my_name.clip_text = true
	my_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	left.add_child(my_name)
	hearts_p = UI.hbox(3)
	left.add_child(hearts_p)
	hud.add_child(left)
	var mid := UI.vbox(0)
	hud_round = UI.title("", 34, C_INK)
	hud_phase = UI.label("", 22, UI.MUTE, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
	mid.add_child(hud_round); mid.add_child(hud_phase)
	hud.add_child(mid)
	var right := UI.vbox(2)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var on := UI.label(opp.get("name", "Rival"), 26, Color("#b3122f"), UI.title_font(), HORIZONTAL_ALIGNMENT_RIGHT)
	on.clip_text = true
	on.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	right.add_child(on)
	hearts_b = UI.hbox(3)
	hearts_b.alignment = BoxContainer.ALIGNMENT_END
	right.add_child(hearts_b)
	hud.add_child(right)
	var pb := UI.button("", Color("#f2efe6"), 20, 64)
	pb.custom_minimum_size = Vector2(64, 64)
	var pic := UI.Icon.new(); pic.kind = "pause"; pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pb.add_child(pic)
	pb.pressed.connect(_toggle_pause)
	hud.add_child(pb)
	root.add_child(hud)
	# board
	board_wrap = Control.new()
	board_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_wrap.clip_contents = true
	board_wrap.custom_minimum_size = Vector2(0, 420)
	root.add_child(board_wrap)
	world = Node2D.new()
	board_wrap.add_child(world)
	arena = Save.arena_index()
	floor_node = ArenaFloor.new(); floor_node.arena = arena
	world.add_child(floor_node)
	board_bg = BoardBg.new(); board_bg.game = self
	world.add_child(board_bg)
	under_fx = FxLayer.new(); under_fx.game = self; under_fx.under = true
	world.add_child(under_fx)
	units_layer = Node2D.new()
	units_layer.y_sort_enabled = true
	world.add_child(units_layer)
	over_fx = FxLayer.new(); over_fx.game = self; over_fx.under = false
	world.add_child(over_fx)
	var frame := Panel.new()
	var fs := StyleBoxFlat.new()
	fs.draw_center = false
	fs.border_color = Color("#3a1a0b"); fs.set_border_width_all(5); fs.set_corner_radius_all(22)
	frame.add_theme_stylebox_override("panel", fs)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_wrap.add_child(frame)
	banner = UI.vbox(2)
	banner.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_title = UI.outlined("", 72)
	banner_sub = UI.outlined("", 36)
	for l in [banner_title, banner_sub]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.add_child(l)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.modulate.a = 0
	board_wrap.add_child(banner)
	board_wrap.gui_input.connect(_board_input)
	board_wrap.resized.connect(_resize)
	# tray
	var tray := UI.vbox(8)
	var pr := UI.hbox(12)
	pr.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_lbl = UI.label("", 28, UI.BROWN, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
	pr.add_child(prompt_lbl)
	speed_btn = UI.button("1x", Color("#f2efe6"), 24, 52)
	speed_btn.custom_minimum_size = Vector2(110, 52)
	speed_btn.pressed.connect(func():
		G.speed = 2 if G.speed == 1 else 1
		speed_btn.text = L("Скорость", "Speed") + " %dx" % G.speed
		Save.set_setting("speed", G.speed))
	pr.add_child(speed_btn)
	tray.add_child(pr)
	pool_grid = GridContainer.new()
	pool_grid.columns = 3
	pool_grid.add_theme_constant_override("h_separation", 10)
	pool_grid.add_theme_constant_override("v_separation", 12)
	# tall phones have room for bigger cards
	card_h = 150.0 + clampf((get_viewport_rect().size.y - 1300.0) * 0.12, 0.0, 34.0)
	var tray_h := card_h * 2.0 + 30.0
	pool_grid.custom_minimum_size = Vector2(0, tray_h)
	tray.add_child(pool_grid)
	# during the fight the cards give way to the state of each lane
	lane_panel = LanePanel.new()
	lane_panel.game = self
	lane_panel.custom_minimum_size = Vector2(0, tray_h)
	lane_panel.visible = false
	tray.add_child(lane_panel)
	root.add_child(tray)

func _resize() -> void:
	W = board_wrap.size.x
	H = board_wrap.size.y
	S = minf(W / 360.0, H / 560.0)
	if W > 8 and H > 8:
		floor_node.set_board(W, H)
	if G.has("phase") and G.phase != "battle":
		_rebuild_plan()

# ======================================================================
# game state
# ======================================================================
func new_game() -> void:
	_gen += 1
	G = {"round": 1, "hearts": {"p": 4, "b": 4}, "lanes": [], "phase": "draft", "pool": [], "order": [], "turn": 0, "sel": -1,
		"lastLoser": "p" if (tips or randf() < 0.5) else "b", "units": [], "fx": [], "shells": [], "t": 0.0, "slow": 0.0, "shake": 0.0, "shakeA": 0.0, "stop": 0.0,
		"speed": int(Save.setting("speed")), "over": false, "first": true, "result": [null, null, null], "ended": false, "surge": false,
		"stats": {"kills": 0, "lanes": 0, "fuses": 0, "tricks": 0, "sweeps": 0, "q": {}}}
	G.uid = 0
	G.lost_r1 = false
	G.spawn = []
	G.roster = _pick_roster()
	for i in 3:
		G.lanes.append({"p": [], "b": [], "buf": {"p": {"sh": 0.0, "ha": 0.0}, "b": {"sh": 0.0, "ha": 0.0}}})
	speed_btn.text = L("Скорость", "Speed") + " %dx" % G.speed
	_resize()
	start_draft()

func card_ids() -> Array:
	# the shared pool draws from this match's roster of the player's unlocked fighters
	var r: Array = G.get("roster", [])
	return r if not r.is_empty() else Save.unlocked()

func _pick_roster() -> Array:
	var all: Array = Save.unlocked()
	if all.size() <= ROSTER_SIZE: return all
	all.shuffle()
	# fighters named by today's quests always make the cut
	var want: Array = Save.quest_units().filter(func(id): return all.has(id))
	var rest: Array = all.filter(func(id): return not want.has(id))
	return (want + rest).slice(0, ROSTER_SIZE)

func start_draft() -> void:
	G.phase = "draft"
	_clear_units()
	G.fx = []
	var Lo: String = G.lastLoser
	var Wi := "b" if Lo == "p" else "p"
	var surge: bool = not G.first and G.hearts[Lo] <= G.hearts[Wi] - 2
	var n := 6 if (G.first or surge) else 5
	if G.first: G.order = [Lo, Wi, Lo, Wi, Lo, Wi]
	elif surge: G.order = [Lo, Wi, Lo, Wi, Lo, Lo]
	else: G.order = [Lo, Wi, Lo, Wi, Lo]
	G.surge = surge
	G.first = false
	G.pool = []
	var weights := {"witch": 0.9, "cactus": 0.8, "moth": 0.9, "hacker": 0.9}
	var avail := {}
	var quest: Array = Save.quest_units()
	for id in card_ids(): avail[id] = weights.get(id, 1.0) * (1.3 if quest.has(id) else 1.0)
	for i in n:
		if randf() < 0.24:
			G.pool.append({"kind": "t", "id": _pick_w({"clover": 1.0, "sauce": 1.0, "jar": 1.1}), "lv": 1, "taken": ""})
		else:
			G.pool.append({"kind": "u", "id": _pick_w(avail), "lv": 2 if (G.round >= 5 and randf() < 0.22) else 1, "taken": ""})
	G.turn = 0
	G.sel = -1
	_render_pool()
	_render_hud()
	_rebuild_plan()
	next_turn()

func _pick_w(o: Dictionary) -> String:
	var s := 0.0
	for k in o: s += o[k]
	var r := randf() * s
	for k in o:
		r -= o[k]
		if r <= 0: return k
	return o.keys()[0]

func next_turn() -> void:
	if G.turn >= G.order.size():
		_set_prompt(L("В бой!", "Brawl!"), true)
		_later(0.65, start_battle)
		return
	var who: String = G.order[G.turn]
	if who == "p" and not _player_can_pick():
		# nothing left that fits anywhere: skip this pick instead of soft-locking
		_set_prompt(L("Ни одна карта не подходит, ход пропущен", "Nothing fits, pick skipped"), true)
		G.turn += 1
		_later(1.2, next_turn)
		return
	if who == "p":
		var surge_txt := L("Рывок! Твой выбор", "Surge! Your pick") if (G.surge and G.order[G.turn] == G.lastLoser) else L("Твой выбор", "Your pick")
		_set_prompt(surge_txt, true)
		_tip_pick()
	else:
		_set_prompt(L("Соперник выбирает…", "Rival is choosing…"), false)
		if _picks == 1 and G.round == 1:
			_tip(L("Соперник берёт из того же набора. Победи на 2 линиях из 3, чтобы выиграть раунд.", "The rival picks from the same cards. Win 2 of 3 lanes to win the round."))
		bot_turn()

func _player_can_pick() -> bool:
	for c in G.pool:
		if c.taken != "": continue
		for li in 3:
			if can_place("p", c, li): return true
	return false

func _set_prompt(t: String, tag: bool) -> void:
	prompt_lbl.text = t
	prompt_lbl.add_theme_color_override("font_color", C_INK if tag else UI.BROWN)

func _later(sec: float, fn: Callable) -> void:
	var g := _gen
	await get_tree().create_timer(sec, false).timeout
	if g == _gen and is_inside_tree():
		fn.call()

# ---------------- placement rules ----------------
func can_place(side: String, card: Dictionary, li: int) -> bool:
	var lane: Dictionary = G.lanes[li]
	if card.kind == "t":
		# own-lane tricks buff the lane itself, so they work on an empty lane too
		if T[card.id].own: return true
		return lane["b" if side == "p" else "p"].size() > 0
	for u in lane[side]:
		if u.id == card.id: return u.lv < 3
	return lane[side].size() < 4

func lane_x(li: int) -> float:
	return (li + 0.5) * W / 3.0

func place(side: String, card: Dictionary, li: int) -> void:
	var lane: Dictionary = G.lanes[li]
	var cx := lane_x(li)
	var cy := H * 0.86 if side == "p" else H * 0.14
	Sfx.play("place")
	if card.kind == "t":
		var t: String = card.id
		if side == "p": G.stats.tricks += 1
		_q("trick:" + t, 1, side)
		if t == "clover": lane.buf[side].sh += 0.45
		elif t == "sauce": lane.buf[side].ha += 0.5
		else:
			var o := "b" if side == "p" else "p"
			var arr: Array = lane[o]
			var best = null
			for u in arr:
				if best == null or u.lv > best.lv: best = u
			if best != null:
				best.lv -= 1
				if best.lv < 1: arr.erase(best)
				burst(cx, H * 0.14 if side == "p" else H * 0.86, C_GOLD, 18)
				G.shake = 0.3; G.shakeA = 6.0
				Sfx.play("zap")
		ring(cx, cy, C_GOLD if t == "jar" else Color("#9dff8a"))
		_rebuild_plan()
		return
	var m = null
	for u in lane[side]:
		if u.id == card.id: m = u
	if m != null:
		m.lv = mini(3, m.lv + card.lv)
		ring(cx, cy, C_GOLD)
		text_fx(cx, cy - 30 * S, "Lv%d!" % m.lv, C_GOLD)
		Sfx.play("fuse")
		if side == "p":
			G.stats.fuses += 1
			if m.lv == 3: Save.quest_event("fuse3")
		_rebuild_plan({"lane": li, "side": side, "id": card.id})
		return
	lane[side].append({"id": card.id, "lv": card.lv})
	ring(cx, cy, C_YOU if side == "p" else C_RIV)
	_rebuild_plan()

func lane_pow(side: String, li: int) -> float:
	var l: Dictionary = G.lanes[li]
	var s := 0.0
	for u in l[side]: s += LV[u.lv] * _lvl_mult(side, u.id)
	return s * (1.0 + l.buf[side].sh * 0.8 + l.buf[side].ha * 0.8)

func _lvl_mult(side: String, id: String) -> float:
	var lvl := Save.unit_level(id) if side == "p" else int(opp.get("levels", {}).get(id, 1))
	return Save.level_mult(lvl)

# ---------------- player input ----------------
func _my_turn() -> bool:
	# G.turn == order.size() during the short "Brawl!" pause before the fight
	return G.phase == "draft" and G.turn < G.order.size() and G.order[G.turn] == "p"

func card_click(i: int) -> void:
	if not _my_turn() or i < 0 or i >= G.pool.size(): return
	var c: Dictionary = G.pool[i]
	if c.taken != "": return
	var legal := false
	for li in 3:
		if can_place("p", c, li): legal = true
	if not legal:
		_set_prompt(L("Ни одна линия не подходит", "No lane can take that one"), true)
		return
	G.sel = -1 if G.sel == i else i
	Sfx.play("pick")
	_render_pool()
	if G.sel != -1:
		var enemy: bool = c.kind == "t" and not T[c.id].own
		_set_prompt(L("Выбери линию соперника", "Tap a rival lane") if enemy else L("Выбери линию на своей половине", "Tap a lane on your half"), true)
	else:
		_set_prompt(L("Твой выбор", "Your pick"), true)
	_tip_pick()

func _board_input(e: InputEvent) -> void:
	# On Android, taps reach Controls as emulated mouse clicks (emulate_mouse_from_touch),
	# and InputEventScreenTouch is not routed to gui_input, so mouse clicks are the only signal.
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if not _my_turn() or G.sel < 0 or G.sel >= G.pool.size(): return
	var li := clampi(int(floor(e.position.x / (W / 3.0))), 0, 2)
	var c: Dictionary = G.pool[G.sel]
	if not can_place("p", c, li):
		text_fx(lane_x(li), H / 2.0, L("Сюда нельзя", "Not there"), C_CREAM)
		return
	place("p", c, li)
	c.taken = "p"
	G.sel = -1
	G.turn += 1
	_picks += 1
	_tip("")
	_render_pool()
	next_turn()

## The lane where this card would fuse for the player, or -1.
func _fuse_lane(card: Dictionary) -> int:
	for li in 3:
		if fuse_level(card, li) > 0: return li
	return -1

## Level the player's fighter reaches if the card goes to this lane (0: no fuse).
func fuse_level(card: Dictionary, li: int) -> int:
	if card.kind != "u": return 0
	for u in G.lanes[li].p:
		if u.id == card.id and u.lv < 3: return mini(3, u.lv + card.lv)
	return 0

# ---------------- first-match tips ----------------
func _build_tips() -> void:
	tip_box = UI.panel(C_CREAM, 18)
	tip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_lbl = UI.label("", 26, C_INK, UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_box.add_child(tip_lbl)
	board_wrap.add_child(tip_box)
	tip_box.visible = false
	tip_arrow = TipArrow.new()
	tip_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_arrow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tip_arrow.visible = false
	add_child(tip_arrow)

## Shows a tip over the board ("" hides it), with an arrow at a global point.
func _tip(text: String, at: Vector2 = Vector2.INF) -> void:
	if not tips: return
	tip_box.visible = text != ""
	tip_lbl.text = text
	_fit_wrapped()
	tip_arrow.visible = at.is_finite()
	if at.is_finite(): tip_arrow.at = at - global_position

## A wrapped label only knows its height once it has its width, one layout pass
## later, so the boxes around the banner and the tip are fitted every frame.
func _fit_wrapped() -> void:
	banner.size = Vector2(W - 40.0, 0)
	banner.position = Vector2(20.0, (H - banner.size.y) / 2.0)
	banner.pivot_offset = banner.size / 2.0
	if tip_box != null:
		tip_box.position = Vector2(24.0, 22.0)
		tip_box.size = Vector2(W - 48.0, 0)

## The tip for the player's turn, by how far the first match has got.
func _tip_pick() -> void:
	if not tips or not _my_turn(): return
	var r := board_wrap.get_global_rect()
	if _picks == 0:
		if G.sel == -1:
			_tip(L("Выбери карту. Нажми на любого бойца внизу.", "Pick a card. Tap any fighter below."),
				pool_grid.global_position + Vector2(pool_grid.size.x / 6.0, 4.0))
		else:
			_tip(L("Теперь нажми на линию на своей половине поля.", "Now tap a lane on your half of the board."),
				r.position + Vector2(r.size.x / 6.0, r.size.y * 0.72))
	elif G.round == 1 and _picks == 1:
		_tip(L("Не оставляй линии пустыми, иначе соперник возьмёт их без боя. Цифры в центре показывают силу сторон.", "Don't leave a lane empty or the rival takes it for free. The numbers in the middle show each side's power."))
	elif G.round == 1 and _picks == 2:
		_tip(L("Одинаковые бойцы на одной линии сливаются и становятся сильнее. Такие карты отмечены зелёной стрелкой.", "The same fighter on the same lane fuses and gets stronger. Look for the green arrow on cards."))
	elif G.round == 2 and G.sel == -1:
		_tip(L("Бойцы остаются на поле до конца матча. Проигравший раунд выбирает первым.", "Fighters stay on the board all match. Whoever lost the round picks first."))
	else:
		_tip("")

# ---------------- bot ----------------
func bot_choice(me: String = "b", skill: float = -1.0) -> Dictionary:
	var foe := "p" if me == "b" else "b"
	var best := {}
	if skill < 0.0: skill = float(opp.get("skill", 0.5))
	var noise := lerpf(1.1, 0.2, clampf(skill, 0.0, 1.0))
	# noise alone hardly hurts the bot, so a weak one also plays some cards at random
	var blunder := randf() < lerpf(0.55, 0.0, clampf(skill / 0.6, 0.0, 1.0))
	for i in G.pool.size():
		var c: Dictionary = G.pool[i]
		if c.taken != "": continue
		for li in 3:
			if not can_place(me, c, li): continue
			var pl: Array = G.lanes[li][foe]
			var pp := lane_pow(foe, li)
			var bp := lane_pow(me, li)
			var v := 0.0
			if c.kind == "t":
				if c.id == "jar":
					var top := 0
					for u in pl: top = maxi(top, u.lv)
					v = (LV[top] - LV[top - 1]) * 1.15 + (0.6 if pp > bp else 0.0)
				else:
					v = bp * 0.33 + (0.5 if absf(pp - bp) < 1.5 else 0.0)
			else:
				var m = null
				for u in G.lanes[li][me]:
					if u.id == c.id: m = u
				v = (LV[mini(3, m.lv + c.lv)] - LV[m.lv] + 0.25) if m != null else LV[c.lv]
				var need := pp - bp
				v *= 1.0 + clampf(need / (pp + bp + 1.0) * 1.6, -0.4, 1.2)
				if pp > 0 and bp == 0: v += 1.6
				if pp == 0 and bp == 0: v += 0.7
				if c.id == "tort" and pl.any(func(u): return u.id == "bees"): v += 0.5
				if c.id == "owl" and pl.any(func(u): return u.id == "cactus"): v += 0.4
				if (c.id == "pyro" or c.id == "lineman" or c.id == "tort") and pl.size() >= 3: v += 0.4
				if c.id == "paparazzi" and pl.any(func(u): return u.id == "golem" or u.id == "biker" or u.id == "cactus"): v += 0.3
				if c.id == "courier" and pl.any(func(u): return ROW[u.id] == 2): v += 0.4
				if c.id == "coach" and G.lanes[li][me].size() >= 2: v += 0.3
			v = randf() if blunder else v + rnd(0.0, noise)
			if best.is_empty() or v > best.v: best = {"i": i, "li": li, "v": v}
	return best

func bot_turn() -> void:
	var ch := bot_choice()
	if ch.is_empty():
		for c in G.pool:
			if c.taken == "":
				c.taken = "b"; break
		G.turn += 1
		_render_pool()
		_later(0.3, next_turn)
		return
	var free := []
	for i in G.pool.size():
		if G.pool[i].taken == "" and i != ch.i: free.append(i)
	var fake: int = free[randi() % free.size()] if free.size() > 0 else ch.i
	var g := _gen
	await get_tree().create_timer(0.35, false).timeout
	if g != _gen: return
	_eye(fake)
	await get_tree().create_timer(0.46, false).timeout
	if g != _gen: return
	_eye(ch.i)
	await get_tree().create_timer(0.56, false).timeout
	if g != _gen: return
	_eye(-1)
	var c: Dictionary = G.pool[ch.i]
	place("b", c, ch.li)
	c.taken = "b"
	G.turn += 1
	_render_pool()
	next_turn()

func _eye(i: int) -> void:
	for k in pool_grid.get_child_count():
		var card: Card = pool_grid.get_child(k)
		card.eye = (k == i)
		card.queue_redraw()
		card.rotation = -0.035 if k == i else 0.0

# ======================================================================
# battle
# ======================================================================
func slots(li: int, side: String, arr: Array) -> Array:
	var rows := [[], [], []]
	for u in arr: rows[ROW[u.id]].append(u)
	var out := []
	for ri in 3:
		var g: Array = rows[ri]
		for k in g.size():
			var n := g.size()
			var x := lane_x(li) + ((float(k) / (n - 1) - 0.5) * W / 5.5 if n > 1 else 0.0)
			# wide fighters (a Lv3 biker) must not hang over the lane or the board edge
			var ur: float = minf(18.0 * S * U[g[k].id].size * (1.0 + 0.12 * (g[k].lv - 1)) * 1.25, W / 6.0)
			x = clampf(x, li * W / 3.0 + ur, (li + 1) * W / 3.0 - ur)
			var y0 := (0.7 + ri * 0.1) * H
			out.append({"u": g[k], "x": x, "y": y0 if side == "p" else H - y0})
	return out

func start_battle() -> void:
	G.phase = "battle"
	G.t = 0.0
	G.rushed = false
	G.heal_count = {}
	G.ended = false
	G.spawn = []
	G.shells = []
	_clear_units()
	_render_hud()
	_render_pool()
	for li in 3:
		for side in ["p", "b"]:
			var lane: Dictionary = G.lanes[li]
			for sl in slots(li, side, lane[side]):
				var u: Dictionary = sl.u
				var m: float = LV[u.lv] * _lvl_mult(side, u.id)
				var n := (5 if u.lv == 3 else 3) if u.id == "bees" else 1
				for j in n:
					var x: float = sl.x + ((j - (n - 1) / 2.0) * 10.0 * S if n > 1 else 0.0)
					var y: float = sl.y + (rnd(-6, 6) * S if n > 1 else 0.0)
					G.units.append(_make_unit(u.id, u.lv, side, li, x, y, m, n))
	for li in 3:
		var p: int = G.lanes[li].p.size()
		var b: int = G.lanes[li].b.size()
		G.result[li] = "p" if (p > 0 and b == 0) else ("b" if (b > 0 and p == 0) else ("d" if (p == 0 and b == 0) else null))
		if G.result[li] != null: lane_flag(li)
	var lv3 := 0
	for li in 3:
		for c in G.lanes[li].p:
			if c.lv == 3: lv3 += 1
	if lv3 >= 2: _q("lv3pair")
	_set_prompt(L("Драка…", "Brawling…"), false)
	_tip("")
	Sfx.play("whoosh")

## One fighter on the board (n > 1 splits a swarm card into bodies).
func _make_unit(id: String, lv: int, side: String, li: int, x: float, y: float, m: float, n: int = 1) -> Dictionary:
	var d: Dictionary = U[id]
	var buf: Dictionary = G.lanes[li].buf[side]
	var hp: float = d.hp * m * (1.0 + buf.sh) / n
	var rate: float = d.rate / (1.0 + buf.ha)
	G.uid += 1
	var unit := {"uid": G.uid, "id": id, "lv": lv, "side": side, "li": li, "x": x, "y": y,
		"hp": hp, "max": hp, "dmg": d.get("dmg", 0) * m / n, "heal": d.get("heal", 0) * m, "zap": d.get("zap", 0) * m, "cd": rnd(0.2, 0.7), "rate": rate,
		"range": d.range * S, "spd": d.spd * S, "r": 18.0 * S * d.size * (1.0 + 0.12 * (lv - 1)), "flash": 0.0, "curse": 0.0,
		"alive": true, "ph": randf() * 6.0, "aD": minf(0.9, rate * 0.85), "moving": false, "ready": 0.0, "hitT": -99.0, "lastAtk": -99.0, "dustT": 0.0,
		"stun": 0.0, "immT": 0.0, "leapT": -1.0, "leaps": 1 if id == "courier" else 0, "hop": 0.0, "bonus": 1.0, "boost": 1.0,
		"charged": false, "charging": false, "owner": -1, "fly": id == "drone", "summon": id == "drone",
		"boom": 60.0 * m if id == "pyro" else 0.0, "haste": 0.0, "whistleT": rnd(0.2, 0.5)}
	if id == "hacker": unit.cd = 0.6
	var v := CritterView.new()
	v.id = id; v.lv = lv; v.side = side; v.r = unit.r; v.auto_time = false
	v.position = Vector2(x, y)
	units_layer.add_child(v)
	unit.v = v
	return unit

func _nearest(u: Dictionary, arr: Array) -> Dictionary:
	var best := {}
	var bd := 1e9
	for o in arr:
		var d := Vector2(u.x - o.x, u.y - o.y).length()
		if d < bd: bd = d; best = o
	return best

func _dist(a: Dictionary, b: Dictionary) -> float:
	return Vector2(a.x - b.x, a.y - b.y).length()

func step(dt: float) -> void:
	G.t += dt
	if G.t >= RUSH_T and not G.rushed and not G.ended:
		G.rushed = true
		_set_prompt(L("Ускорение! Урон растёт", "Rush! Damage is rising"), true)
		G.shake = maxf(G.shake, 0.2); G.shakeA = maxf(G.shakeA, 4.0)
		Sfx.play("whistle")
	var us: Array = G.units
	# whistle aura: the best coach in a lane speeds up his side of it
	var haste := {}
	for u in us:
		if u.alive and u.id == "coach" and u.stun <= 0:
			var key := "%d%s" % [u.li, u.side]
			haste[key] = maxf(haste.get(key, 0.0), 0.35 if u.lv == 3 else 0.2)
	for u in us:
		if not u.alive: continue
		u.moving = false
		u.ready = 0.0
		u.charging = false
		u.flash = maxf(0.0, u.flash - dt)
		u.curse = maxf(0.0, u.curse - dt)
		if u.leapT >= 0.0:
			_leap_step(u, dt)
			continue
		if u.stun > 0:
			u.stun -= dt
			continue
		u.haste = haste.get("%d%s" % [u.li, u.side], 0.0)
		u.cd -= dt * (0.6 if u.curse > 0 else 1.0) * (1.0 + u.haste)
		var foes := us.filter(func(o): return o.alive and o.li == u.li and o.side != u.side)
		if foes.is_empty(): continue
		if u.id == "coach":
			u.whistleT -= dt
			if u.whistleT <= 0:
				u.whistleT = 2.6
				G.fx.append({"k": "ring", "x": u.x, "y": u.y, "c": Color("#fff6b0"), "t": 0.5, "m": 0.5})
				if G.t < 1.0: Sfx.play("whistle")
		if u.id == "witch":
			var al := us.filter(func(o): return o.alive and o.side == u.side and o.li == u.li and o.hp < o.max)
			al.sort_custom(func(a, b): return a.hp / a.max < b.hp / b.max)
			var in_r := al.filter(func(o): return _dist(o, u) <= u.range)
			var nf := _nearest(u, foes)
			if _dist(nf, u) > u.range * 1.05: _move(u, nf, dt)
			if in_r.size() > 0 and u.cd > 0 and u.cd < u.aD * 0.45: u.ready = 1.0 - u.cd / (u.aD * 0.45)
			if u.cd <= 0 and in_r.size() > 0:
				u.cd = u.rate; u.lastAtk = G.t
				for t in in_r.slice(0, 2 if u.lv == 3 else 1):
					var key := str(t.uid)
					var c: int = G.heal_count.get(key, 0)
					var h: float = u.heal * pow(0.9, c)
					G.heal_count[key] = c + 1
					var h0: float = t.hp
					t.hp = minf(t.max, t.hp + h)
					_q("heal", t.hp - h0, u.side)
					G.fx.append({"k": "heal", "x1": u.x, "y1": u.y, "x2": t.x, "y2": t.y, "t": 0.45, "m": 0.45})
					Sfx.play("heal")
					text_fx(t.x, t.y - t.r, "+%d" % round(h), Color("#9dff8a"))
			elif u.cd <= 0 and in_r.is_empty() and _dist(nf, u) <= u.range + nf.r:
				# nobody to heal: a crystal shard at the nearest foe
				u.cd = u.rate; u.lastAtk = G.t
				hit(u, nf, u.zap)
				G.fx.append({"k": "heal", "x1": u.x, "y1": u.y, "x2": nf.x, "y2": nf.y, "t": 0.22, "m": 0.22, "side": u.side})
				Sfx.play("shot")
			continue
		if u.id == "courier" and u.leaps > 0 and G.t > 0.35 and _start_leap(u, foes):
			continue
		var tg := _nearest(u, foes)
		var d := _dist(tg, u)
		var keep: float = KEEP.get(u.id, 0) * S
		if keep > 0 and d < keep and u.spd > 0 and u.cd > u.aD * 0.5:
			var dx: float = u.x - tg.x
			var dy: float = u.y - tg.y
			var dd := maxf(0.001, Vector2(dx, dy).length())
			var ny: float = u.y + dy / dd * u.spd * 0.55 * dt
			if ny > u.r * 1.2 and ny < H - u.r * 1.2:
				u.moving = true
				u.x += dx / dd * u.spd * 0.3 * dt
				u.y = ny
		if u.id == "hacker":
			_hacker_step(u, tg, d, dt)
			continue
		# Separation keeps bodies (a.r + b.r) * 0.9 apart, so big melee units
		# (Lv2-3 cop, vending bot) could never close to range + target radius.
		# Touching distance always counts as in reach.
		var reach: float = maxf(u.range + tg.r, (u.r + tg.r) * 0.9 + 4.0 * S)
		if d > reach:
			if u.spd > 0:
				if u.id == "biker":
					# a long enough run-up arms the ram
					if not u.charged and d > reach + 60.0 * S:
						u.charged = true
						Sfx.play("rev")
					u.boost = 2.4 if u.charged else 1.0
					u.charging = u.charged
				_move(u, tg, dt)
			continue
		u.boost = 1.0
		if u.cd > 0:
			if u.cd < u.aD * 0.45: u.ready = 1.0 - u.cd / (u.aD * 0.45)
			continue
		u.cd = u.rate; u.lastAtk = G.t
		var melee: bool = U[u.id].range < 40
		if melee:
			var dmg: float = u.dmg * u.bonus
			u.bonus = 1.0
			if u.id == "biker" and u.charged:
				u.charged = false
				_q("ram", 1, u.side)
				dmg *= 2.0
				_knock(tg, u, 34.0 * S)
				if u.lv == 3: _stun(tg, 0.9)
				G.shake = maxf(G.shake, 0.2); G.shakeA = maxf(G.shakeA, 6.0)
			hit(u, tg, dmg)
		elif u.id == "tort" or u.id == "pyro":
			var R: float = U[u.id].splash * S * ((1.6 if u.id == "tort" else 1.4) if u.lv == 3 else 1.0)
			G.fx.append({"k": "shell", "x1": u.x, "y1": u.y, "x2": tg.x, "y2": tg.y, "t": 0.5, "m": 0.5, "pyro": u.id == "pyro"})
			G.shells.append({"at": G.t + 0.5, "x2": tg.x, "y2": tg.y, "R": R, "src": u, "side": u.side, "li": u.li, "dmg": u.dmg, "pyro": u.id == "pyro"})
			Sfx.play("crackle" if u.id == "pyro" else "amp")
		elif u.id == "lineman":
			_chain(u, tg, foes)
		else:
			var ts := [tg]
			if (u.id == "owl" or u.id == "moth") and u.lv == 3:
				var rest := foes.filter(func(o): return o.uid != tg.uid)
				if u.id == "owl": rest.sort_custom(func(a, b): return _dist(a, tg) < _dist(b, tg))
				if rest.size() > 0: ts.append(rest[0])
			var kind: String = {"owl": "arrow", "moth": "hex", "coach": "ball", "paparazzi": "flash", "drone": "laser"}.get(u.id, "arrow")
			for t in ts:
				hit(u, t, u.dmg)
				G.fx.append({"k": kind, "x1": u.x, "y1": u.y - u.hop, "x2": t.x, "y2": t.y, "t": 0.22, "m": 0.22, "side": u.side})
				if u.id == "moth":
					if t.alive and t.curse <= 0: _q("curse", 1, u.side)
					t.curse = 2.5
				if u.id == "paparazzi" and _stun(t, 0.9 if u.lv == 3 else 0.7): _q("stun", 1, u.side)
			if u.id == "paparazzi" and u.lv == 3:
				for o in foes:
					if o.uid != tg.uid and _dist(o, tg) <= 50.0 * S and _stun(o, 0.9): _q("stun", 1, u.side)
			Sfx.play({"owl": "shot", "moth": "goo", "coach": "ball", "paparazzi": "flash", "drone": "beep"}.get(u.id, "shot"))
	# summons join once the loop is done
	if not G.spawn.is_empty():
		us.append_array(G.spawn)
		G.spawn.clear()
	# separation
	for i in us.size():
		var a: Dictionary = us[i]
		if not a.alive or a.leapT >= 0.0: continue
		for j in range(i + 1, us.size()):
			var b: Dictionary = us[j]
			if not b.alive or b.li != a.li or b.leapT >= 0.0 or b.fly != a.fly: continue
			var dx: float = b.x - a.x
			var dy: float = b.y - a.y
			var dd := maxf(0.001, Vector2(dx, dy).length())
			var m: float = (a.r + b.r) * 0.9
			if dd < m:
				var p := (m - dd) / 2.0
				var nx := dx / dd
				var ny := dy / dd
				if a.spd > 0: a.x -= nx * p; a.y -= ny * p
				if b.spd > 0: b.x += nx * p; b.y += ny * p
		var lo: float = a.li * W / 3.0 + a.r + 4
		var hi: float = (a.li + 1) * W / 3.0 - a.r - 4
		a.x = clampf(a.x, lo, hi)
		a.y = clampf(a.y, a.r, H - a.r)
	# shells land by the fight clock: the effects list is aged by the drawing
	# layer, and a frame longer than one step used to drop shells before they hit
	for f in G.shells.duplicate():
		if G.t >= f.at:
			G.shells.erase(f)
			for o in us:
				if o.alive and o.li == f.li and o.side != f.side and Vector2(o.x - f.x2, o.y - f.y2).length() <= f.R:
					hit(f.src, o, f.dmg)
					_q("blast" if f.pyro else "splash", 1, f.side)
			G.fx.append({"k": "boom", "x": f.x2, "y": f.y2, "R": f.R, "t": 0.35, "m": 0.35, "c": Color(1, 0.4, 0.25) if f.pyro else Color(1, 0.62, 0.26)})
			G.shake = maxf(G.shake, 0.18); G.shakeA = maxf(G.shakeA, 4.5); G.stop = maxf(G.stop, 0.05)
			for i in 5: dust(f.x2 + rnd(-f.R, f.R) * 0.7, f.y2 + rnd(-4, 4), f.R * 0.5)
			Sfx.play("boom" if f.pyro else "wub")
	# lane resolution
	for li in 3:
		if G.result[li] != null: continue
		var pa := us.any(func(o): return o.alive and o.li == li and o.side == "p")
		var ba := us.any(func(o): return o.alive and o.li == li and o.side == "b")
		if not pa or not ba:
			G.result[li] = "p" if pa else ("b" if ba else "d")
			lane_flag(li)
	if G.t > 30:
		for li in 3:
			if G.result[li] == null:
				var hp := func(s): return us.filter(func(o): return o.alive and o.li == li and o.side == s and not o.summon).reduce(func(acc, o): return acc + o.hp / o.max, 0.0)
				var a: float = hp.call("p")
				var b: float = hp.call("b")
				G.result[li] = "d" if absf(a - b) < 0.05 else ("p" if a > b else "b")
				lane_flag(li)
	if not G.ended and G.result.all(func(r): return r != null):
		G.ended = true
		G.slow = 0.9
		_later(1.3, end_round)

func _move(u: Dictionary, t: Dictionary, dt: float) -> void:
	u.moving = true
	u.dustT -= dt
	if u.dustT <= 0:
		u.dustT = 0.1 if (u.id == "frog" or u.boost > 1.0) else 0.2
		dust(u.x, u.y + u.r * 0.95, u.r)
	var dx: float = t.x - u.x
	var dy: float = t.y - u.y
	var d := maxf(0.001, Vector2(dx, dy).length())
	u.x += dx / d * u.spd * u.boost * dt
	u.y += dy / d * u.spd * u.boost * dt

## Courier: jump over the front line to the farthest foe.
func _start_leap(u: Dictionary, foes: Array) -> bool:
	var far := {}
	var fd := 70.0 * S
	for o in foes:
		var dd := _dist(o, u)
		if dd > fd: fd = dd; far = o
	if far.is_empty(): return false
	u.leaps -= 1
	_q("leap", 1, u.side)
	u.leapT = 0.0
	u.leapTg = far
	u.lx0 = u.x; u.ly0 = u.y
	dust(u.x, u.y + u.r * 0.95, u.r)
	Sfx.play("whoosh")
	return true

func _leap_step(u: Dictionary, dt: float) -> void:
	var tg: Dictionary = u.leapTg
	u.leapT += dt
	var q := minf(1.0, u.leapT / LEAP_T)
	var dx: float = tg.x - u.lx0
	var dy: float = tg.y - u.ly0
	var dd := maxf(0.001, Vector2(dx, dy).length())
	var gap: float = minf(dd, (u.r + tg.r) * 0.95)
	u.x = lerpf(u.lx0, tg.x - dx / dd * gap, q)
	u.y = lerpf(u.ly0, tg.y - dy / dd * gap, q)
	u.hop = sin(q * PI) * 70.0 * S
	if q >= 1.0:
		u.leapT = -1.0
		u.hop = 0.0
		u.bonus = 1.6
		u.cd = minf(u.cd, 0.05)
		for i in 3: dust(u.x + rnd(-8, 8) * S, u.y + u.r * 0.95, u.r)
		G.shake = maxf(G.shake, 0.1); G.shakeA = maxf(G.shakeA, 3.0)
		Sfx.play("place")

## Hacker: keeps back and launches drones (2, Lv3: 3) that fight for him.
func _hacker_step(u: Dictionary, tg: Dictionary, d: float, dt: float) -> void:
	if d > u.range + tg.r: _move(u, tg, dt)
	var cap := 3 if u.lv == 3 else 2
	var mine := 0
	for o in G.units:
		if o.alive and o.owner == u.uid: mine += 1
	for o in G.spawn:
		if o.owner == u.uid: mine += 1
	if mine >= cap:
		u.cd = maxf(u.cd, u.rate * 0.5)
		return
	if u.cd > 0:
		if u.cd < u.aD * 0.45: u.ready = 1.0 - u.cd / (u.aD * 0.45)
		return
	u.cd = u.rate; u.lastAtk = G.t
	var m: float = (1.0 + 0.6 * (u.lv - 1)) * _lvl_mult(u.side, "hacker")
	var fwd := -1.0 if u.side == "p" else 1.0
	var dr := _make_unit("drone", u.lv, u.side, u.li, u.x + rnd(-10, 10) * S, u.y + fwd * u.r * 1.3, m)
	dr.owner = u.uid
	dr.cd = 0.5
	G.spawn.append(dr)
	_q("drone", 1, u.side)
	ring(dr.x, dr.y, Color("#5dff7a"))
	Sfx.play("drone")

## Lineman: the bolt jumps to the nearest unhit foe (Lv3: twice) at 60%.
func _chain(u: Dictionary, tg: Dictionary, foes: Array) -> void:
	var pts := [Vector2(u.x, u.y - u.r * 0.4), Vector2(tg.x, tg.y - tg.r * 0.3)]
	var done := {tg.uid: true}
	hit(u, tg, u.dmg)
	var n := 1
	var last := tg
	for j in (2 if u.lv == 3 else 1):
		var nb := {}
		var bd := 90.0 * S
		for o in foes:
			if not o.alive or done.has(o.uid): continue
			var dd := _dist(o, last)
			if dd <= bd: bd = dd; nb = o
		if nb.is_empty(): break
		done[nb.uid] = true
		hit(u, nb, u.dmg * 0.6)
		n += 1
		pts.append(Vector2(nb.x, nb.y - nb.r * 0.3))
		last = nb
	G.fx.append({"k": "bolt", "pts": pts, "t": 0.25, "m": 0.25})
	_q("zap", n, u.side)
	Sfx.play("zap")

## Returns false when the target is immune (or gone).
func _stun(t: Dictionary, sec: float) -> bool:
	if not t.alive or G.t < t.immT: return false
	t.stun = maxf(t.stun, sec)
	# a short immunity after each stun, so nobody gets locked down for good
	t.immT = G.t + sec + 1.5
	return true

func _knock(t: Dictionary, src: Dictionary, dist: float) -> void:
	if not t.alive or t.spd <= 0: return
	var dx: float = t.x - src.x
	var dy: float = t.y - src.y
	var dd := maxf(0.001, Vector2(dx, dy).length())
	t.x += dx / dd * dist
	t.y = clampf(t.y + dy / dd * dist, t.r, H - t.r)
	dust(t.x, t.y + t.r * 0.95, t.r)

## Melee fighters each have their own impact; ranged hits use the generic ones.
func _hit_sound(src: Dictionary, dmg: float, heavy: bool) -> String:
	match src.id:
		"golem": return "baton"
		"frog": return "slash"
		"bees": return "punch"
		"cactus": return "clang"
		"courier": return "lock"
		"biker": return "crash" if dmg >= 2.0 * float(src.dmg) else "punch"
	return "hit_heavy" if heavy else "hit"

func hit(src: Dictionary, t: Dictionary, dmg: float) -> void:
	if not t.alive: return
	dmg *= rush()
	if t.id == "golem": _q("tank:golem", minf(dmg, t.hp), t.side)
	t.hp -= dmg
	t.flash = 0.12
	t.hitT = G.t
	var heavy: bool = dmg >= 24 or src.id == "golem" or src.id == "cactus" or src.id == "biker"
	spark(t.x, t.y - t.r * 0.3, 1.4 if heavy else 1.0, src.id)
	if heavy:
		G.shake = maxf(G.shake, 0.14); G.shakeA = maxf(G.shakeA, 6.0 if dmg >= 50 else 3.5); G.stop = maxf(G.stop, 0.055)
		_haptic(18)
	Sfx.play(_hit_sound(src, dmg, heavy))
	if src.lv == 3 and src.id == "frog": src.hp = minf(src.max, src.hp + dmg * 0.4)
	if t.lv == 3 and U[t.id].perk == "scald" and U[src.id].range < 40 and src.alive:
		src.hp -= dmg * 0.3
		src.flash = 0.12
		if src.hp <= 0:
			kill(src)
			if not src.summon: _q("kill:" + t.id, 1, t.side)
	if dmg >= 6: text_fx(t.x + rnd(-6, 6), t.y - t.r - t.hop, str(int(round(dmg))), C_CREAM)
	if t.hp <= 0:
		kill(t)
		if src.side != t.side and not t.summon: _q("kill:" + src.id, 1, src.side)
		# a Lv3 courier leaps again after each takedown
		if src.id == "courier" and src.lv == 3 and src.alive: src.leaps = 1

## Damage multiplier of the sudden rush (1 before RUSH_T).
func rush() -> float:
	return 1.0 + RUSH_RATE * maxf(0.0, G.t - RUSH_T)

func kill(u: Dictionary) -> void:
	if not u.alive: return
	u.alive = false
	u.deadT = G.t
	u.hop = 0.0
	u.leapT = -1.0
	G.stop = maxf(G.stop, 0.08); G.shake = maxf(G.shake, 0.12); G.shakeA = maxf(G.shakeA, 3.0)
	if u.side == "b" and not u.summon: G.stats.kills += 1
	Sfx.play("pop")
	_haptic(30)
	if u.id == "hacker":
		# the drones go down with their pilot
		for o in G.units + G.spawn:
			if o.alive and o.owner == u.uid: kill(o)
	if u.id == "pyro" and u.boom > 0:
		var R: float = (75.0 if u.lv == 3 else 55.0) * S
		G.fx.append({"k": "boom", "x": u.x, "y": u.y, "R": R, "t": 0.4, "m": 0.4, "c": Color(1, 0.4, 0.25)})
		burst(u.x, u.y, Color("#ffd23a"), 10)
		G.shake = maxf(G.shake, 0.25); G.shakeA = maxf(G.shakeA, 7.0)
		Sfx.play("boom")
		for o in G.units:
			if o.alive and o.li == u.li and o.side != u.side and _dist(o, u) <= R:
				hit(u, o, u.boom)
				_q("blast", 1, u.side)

func _haptic(ms: int) -> void:
	if Save.setting("haptics"):
		Input.vibrate_handheld(ms)

func spark(x: float, y: float, k: float, id: String) -> void:
	var col: Color = {"tort": Color("#ffb03a"), "moth": Color("#7dff6a"), "golem": Color("#9ff6ff"), "frog": Color("#ff9cf5"), "courier": Color("#ff9cf5"),
		"lineman": Color("#9ff6ff"), "pyro": Color("#ffb03a"), "paparazzi": Color("#ffffff"), "drone": Color("#9dffea")}.get(id, Color("#fff6b0"))
	G.fx.append({"k": "spark", "x": x, "y": y, "t": 0.22, "m": 0.22, "s": k, "c": col, "a": randf() * TAU})
	for i in 4:
		var a := randf() * TAU
		var v := rnd(60, 130) * k
		G.fx.append({"k": "bit", "x": x, "y": y, "vx": cos(a) * v, "vy": sin(a) * v - 60, "c": col, "t": 0.35, "m": 0.35, "rot": a})

func dust(x: float, y: float, s: float) -> void:
	G.fx.append({"k": "dust", "x": x + rnd(-3, 3), "y": y, "t": 0.45, "m": 0.45, "s": s})

func lane_flag(li: int) -> void:
	G.fx.append({"k": "flag", "li": li, "t": 99.0, "m": 99.0, "res": G.result[li]})
	if G.result[li] != "p": return
	G.stats.lanes += 1
	# quest lanes need a fight: an empty rival lane is a free win
	var mine: Array = G.lanes[li].p
	var theirs: int = G.lanes[li].b.size()
	if theirs == 0: return
	for c in mine: _q("lane:" + c.id)
	if mine.size() == 4: _q("full4")
	if mine.size() == 1 and theirs >= 2: _q("solo")

## Counts toward a daily quest (see Save.QUEST_POOL); only the player's side
## counts. Sent to Save.quest_event() when the match ends.
func _q(key: String, n: float = 1.0, side: String = "p") -> void:
	if side != "p" or n <= 0.0: return
	G.stats.q[key] = G.stats.q.get(key, 0.0) + n

func ring(x: float, y: float, c: Color) -> void:
	G.fx.append({"k": "ring", "x": x, "y": y, "c": c, "t": 0.5, "m": 0.5})

func text_fx(x: float, y: float, s: String, c: Color) -> void:
	G.fx.append({"k": "txt", "x": x, "y": y, "s": s, "c": c, "t": 0.8, "m": 0.8})

func burst(x: float, y: float, c: Color, n: int) -> void:
	for i in n:
		var a := rnd(0, TAU)
		var v := rnd(40, 140) * S
		G.fx.append({"k": "bit", "x": x, "y": y, "vx": cos(a) * v, "vy": sin(a) * v, "c": c, "t": rnd(0.4, 0.8), "m": 0.8, "rot": rnd(0, 6)})

func end_round() -> void:
	var p: int = G.result.count("p")
	var b: int = G.result.count("b")
	var msg := ""
	var sub := ""
	if p > b:
		var l := 2 if (b == 0 and p == 3) else 1
		G.hearts.b -= l
		G.lastLoser = "b"
		msg = L("Раунд выигран", "Round won")
		sub = L("Всухую! Соперник теряет 2 сердца", "Sweep! Rival loses 2 hearts") if l == 2 else L("Соперник теряет сердце", "Rival loses a heart")
		if l == 2: G.stats.sweeps += 1
		_q("rounds")
		Sfx.play("round_win")
	elif b > p:
		var l := 2 if (p == 0 and b == 3) else 1
		G.hearts.p -= l
		G.lastLoser = "p"
		if G.round == 1: G.lost_r1 = true
		msg = L("Раунд проигран", "Round lost")
		sub = L("Всухую! Ты теряешь 2 сердца", "Swept! You lose 2 hearts") if l == 2 else L("Ты теряешь сердце", "You lose a heart")
		G.shake = 0.6; G.shakeA = 6.0
		Sfx.play("round_lose")
	else:
		msg = L("Ничья", "Draw")
		sub = L("Сердца целы", "No hearts lost")
		G.lastLoser = "b" if G.lastLoser == "p" else "p"
	G.hearts.p = maxi(0, G.hearts.p)
	G.hearts.b = maxi(0, G.hearts.b)
	_render_hud()
	show_banner(msg, sub)
	_later(2.0, func():
		if G.hearts.p <= 0 or G.hearts.b <= 0 or G.round >= 14:
			game_over()
			return
		G.round += 1
		start_draft())

func game_over() -> void:
	G.over = true
	G.phase = "over"
	var res := "draw"
	if G.hearts.p > G.hearts.b: res = "win"
	elif G.hearts.p < G.hearts.b: res = "loss"
	_finish(res)

func _finish(res: String) -> void:
	_gen += 1
	Save.d.tutorial = false
	if res == "win":
		if G.hearts.p >= 4: _q("flawless")
		if G.get("lost_r1", false): _q("comeback")
	for k in G.stats.q:
		Save.quest_event(k, int(round(G.stats.q[k])))
	Save.quest_event("lanes6", G.stats.lanes)
	Save.quest_event("kills25", G.stats.kills)
	Save.quest_event("fuse", G.stats.fuses)
	Save.quest_event("tricks", G.stats.tricks)
	if G.stats.sweeps > 0: Save.quest_event("sweep", G.stats.sweeps)
	Save.d.stats.kills = int(Save.d.stats.kills) + G.stats.kills
	Save.d.stats.lanes = int(Save.d.stats.lanes) + G.stats.lanes
	Save.d.stats.fuses = int(Save.d.stats.fuses) + G.stats.fuses
	Save.d.stats.sweeps = int(Save.d.stats.sweeps) + G.stats.sweeps
	finished.emit(res, {"rounds": G.round, "hearts": [G.hearts.p, G.hearts.b], "stats": G.stats})

func show_banner(m: String, s: String) -> void:
	banner_title.text = m
	banner_sub.text = s
	banner_title.add_theme_font_size_override("font_size", int(clampf(W * 0.1, 40, 72)))
	banner_sub.add_theme_font_size_override("font_size", int(clampf(W * 0.05, 24, 36)))
	_fit_wrapped()
	var tw := create_tween()
	banner.modulate.a = 0
	banner.scale = Vector2(0.6, 0.6)
	tw.tween_property(banner, "modulate:a", 1.0, 0.24)
	tw.parallel().tween_property(banner, "scale", Vector2(1.08, 1.08), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.16)
	tw.tween_interval(0.88)
	tw.tween_property(banner, "modulate:a", 0.0, 0.32)

# ======================================================================
# views
# ======================================================================
func _clear_units() -> void:
	for c in units_layer.get_children(): c.queue_free()
	plan_views.clear()
	G.units = []

func _rebuild_plan(fuse_at: Dictionary = {}) -> void:
	if not G.has("phase") or G.phase == "battle": return
	for c in units_layer.get_children(): c.queue_free()
	plan_views.clear()
	for li in 3:
		for side in ["p", "b"]:
			var k := 0
			for sl in slots(li, side, G.lanes[li][side]):
				var u: Dictionary = sl.u
				var r: float = 18.0 * S * U[u.id].size * (1.0 + 0.12 * (u.lv - 1))
				# a swarm card shows all its bodies, as in the fight
				var n := (5 if u.lv == 3 else 3) if u.id == "bees" else 1
				for j in n:
					var v := CritterView.new()
					v.id = u.id; v.lv = u.lv; v.side = side; v.r = r
					var off := Vector2((j - (n - 1) / 2.0) * r * 0.95, (j % 2) * r * 0.7) if n > 1 else Vector2.ZERO
					v.position = Vector2(clampf(sl.x + off.x, li * W / 3.0 + r, (li + 1) * W / 3.0 - r), sl.y + off.y)
					v.t = k + li + randf()
					units_layer.add_child(v)
					if not fuse_at.is_empty() and fuse_at.lane == li and fuse_at.side == side and fuse_at.id == u.id:
						v.set_meta("fuse_t", 0.0)
					plan_views.append(v)
				k += 1
	# prepare frames for everyone on the board while the draft goes on
	for li in 3:
		for side in ["p", "b"]:
			for u in G.lanes[li][side]:
				var bs := clampf(absf(get_global_transform_with_canvas().get_scale().x), 1.0, 1.5)
				Frames.want(Frames.get_combo(u.id, u.lv, 18.0 * S * U[u.id].size * (1.0 + 0.12 * (u.lv - 1)) * bs))
				if u.id == "hacker":
					Frames.want(Frames.get_combo("drone", u.lv, 18.0 * S * U.drone.size * (1.0 + 0.12 * (u.lv - 1)) * bs))

func _process(rdt: float) -> void:
	rdt = minf(0.05, rdt)
	_time += rdt
	if G.is_empty(): return
	if pause_layer != null and pause_layer.visible: return
	var sx := 0.0
	var sy := 0.0
	if G.shake > 0:
		G.shake -= rdt
		var A: float = G.shakeA if G.shakeA > 0 else 5.0
		sx = rnd(-A, A); sy = rnd(-A, A)
		if G.shake <= 0: G.shakeA = 0.0
	world.position = Vector2(sx, sy)
	var fdt: float = rdt
	if G.phase == "battle":
		var sp: float = G.speed * (0.3 if G.slow > 0 else 1.0)
		G.slow = maxf(0.0, G.slow - rdt)
		if G.stop > 0:
			G.stop -= rdt
			sp = 0.0
		fdt = rdt * sp
		_acc += rdt * sp
		while _acc >= 1.0 / 60.0:
			step(1.0 / 60.0)
			_acc -= 1.0 / 60.0
		_update_battle_views()
	else:
		for v in plan_views:
			if not is_instance_valid(v): continue
			if v.has_meta("fuse_t"):
				var ft: float = v.get_meta("fuse_t") + rdt
				v.set_meta("fuse_t", ft)
				if ft < Critters.DUR.fuse: v.set_anim("fuse", ft / Critters.DUR.fuse)
				else:
					v.remove_meta("fuse_t"); v.set_anim("idle")
			v.t += rdt
			v.refresh()
	_fit_wrapped()
	under_fx.dt = fdt
	over_fx.dt = fdt
	under_fx.queue_redraw()
	over_fx.queue_redraw()
	board_bg.queue_redraw()
	if lane_panel.visible: lane_panel.queue_redraw()

func _update_battle_views() -> void:
	for u in G.units:
		var v: CritterView = u.v
		if not is_instance_valid(v): continue
		var anim := "idle"
		var p := 0.0
		if not u.alive:
			var q: float = (G.t - u.deadT) / 1.0
			if q > 1.0:
				v.visible = false
				continue
			anim = "death"; p = q
		elif u.leapT >= 0.0:
			anim = "attack"; p = 0.42 * minf(1.0, u.leapT / LEAP_T)
		elif u.stun > 0:
			anim = "idle"
		elif G.t - u.hitT < 0.4:
			anim = "hit"; p = (G.t - u.hitT) / 0.4
		elif G.t - u.lastAtk < u.aD * 0.55:
			anim = "attack"; p = 0.42 + (G.t - u.lastAtk) / (u.aD * 0.55) * 0.58
		elif u.ready > 0:
			anim = "attack"; p = 0.42 * u.ready
		elif u.moving:
			anim = "walk"
		v.position = Vector2(u.x, u.y)
		v.lift = u.hop
		v.t = _time + u.ph
		v.set_anim(anim, minf(1.0, p))
		v.refresh()

# ---------------- HUD / pool ----------------
func _render_hud() -> void:
	hud_round.text = L("Раунд %d", "Round %d") % G.round
	hud_phase.text = L("Драка", "Brawl") if G.phase == "battle" else (L("Выбор · Рывок", "Draft · Surge") if G.surge else L("Выбор", "Draft"))
	for hb in [hearts_p, hearts_b]:
		for c in hb.get_children(): c.queue_free()
	for i in 4:
		for pair in [[hearts_p, "p", C_YOU], [hearts_b, "b", C_RIV]]:
			var ic := UI.Icon.new()
			ic.kind = "heart" if i < G.hearts[pair[1]] else "heart_off"
			ic.col = pair[2]
			ic.custom_minimum_size = Vector2(30, 30)
			pair[0].add_child(ic)

func _render_pool() -> void:
	for c in pool_grid.get_children(): c.queue_free()
	pool_grid.visible = G.phase != "battle"
	lane_panel.visible = G.phase == "battle"
	if G.phase == "battle":
		return
	for i in G.pool.size():
		var c: Dictionary = G.pool[i]
		var card := Card.new()
		card.data = c
		card.sel = G.sel == i
		card.fuses = c.taken == "" and c.kind == "u" and _fuse_lane(c) >= 0
		card.custom_minimum_size = Vector2(0, card_h)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx: int = i
		card.pressed.connect(func(): card_click(idx))
		pool_grid.add_child(card)

## Android back button: opens the pause menu, or closes it again.
func on_back() -> bool:
	if not G.get("over", false):
		_toggle_pause()
	return true

## The app went to the background: pause so the match waits for the player.
func on_app_paused() -> void:
	if G.get("over", false): return
	if pause_layer == null or not pause_layer.visible:
		_toggle_pause()

func _toggle_pause() -> void:
	if pause_layer == null:
		pause_layer = ColorRect.new()
		(pause_layer as ColorRect).color = Color(0.1, 0.05, 0.02, 0.6)
		pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pause_layer.add_child(center)
		var pnl := UI.panel()
		pnl.custom_minimum_size = Vector2(480, 0)
		var v := UI.vbox(16)
		v.add_child(UI.title(L("Пауза", "Paused"), 56))
		var res := UI.button(L("Продолжить", "Resume"))
		res.pressed.connect(_toggle_pause)
		v.add_child(res)
		var give := UI.button(L("Сдаться", "Surrender"), Color("#ff8a8a"))
		give.name = "Surrender"
		give.pressed.connect(func():
			if not give.has_meta("sure"):
				give.set_meta("sure", true)
				give.text = L("Точно сдаться?", "Really surrender?")
				return
			pause_layer.visible = false
			get_tree().paused = false
			_finish("loss"))
		v.add_child(give)
		pnl.add_child(v)
		center.add_child(pnl)
		pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(pause_layer)
		pause_layer.visible = false
	var gb: Button = pause_layer.find_child("Surrender", true, false)
	gb.remove_meta("sure")
	gb.text = L("Сдаться", "Surrender")
	pause_layer.visible = not pause_layer.visible
	get_tree().paused = pause_layer.visible

# ======================================================================
# drawing layers
# ======================================================================
## The arena floor, baked once per board size (see ArenaArt).
class ArenaFloor extends Node2D:
	var arena := 0
	var w := 0.0
	var h := 0.0
	var tex: Texture2D
	func set_board(nw: float, nh: float) -> void:
		if is_equal_approx(nw, w) and is_equal_approx(nh, h): return
		w = nw; h = nh
		tex = null
		queue_redraw()
		var want := Vector2(w, h)
		var sc := ArenaArt.pixel_scale(self)
		ArenaArt.last_board = want
		ArenaArt.last_scale = sc
		ArenaArt.bake(self, arena, want, sc, false, func(t):
			if is_instance_valid(self) and want == Vector2(w, h):
				tex = t
				queue_redraw())
	func _draw() -> void:
		if w <= 0.0: return
		if tex != null: draw_texture_rect(tex, Rect2(0, 0, w, h), false)
		else: ArenaArt.draw_fallback(self, arena, w, h)

class BoardBg extends Node2D:
	var game
	var cv := Cv.new()
	func _draw() -> void:
		var g = game
		var W: float = g.W
		var H: float = g.H
		cv.bind(self)
		ArenaArt.draw_ambient(cv, g.arena, W, H, g._time)
		if g.G.is_empty(): return
		var G: Dictionary = g.G
		if G.phase == "draft" and G.sel != -1:
			var card: Dictionary = G.pool[G.sel]
			var pulse: float = 0.25 + 0.15 * sin(g._time * 6.0)
			for li in 3:
				if g.can_place("p", card, li):
					var enemy: bool = card.kind == "t" and not Battle.T[card.id].own
					var fuse_lv: int = g.fuse_level(card, li)
					var hl := Color(0.37, 0.95, 0.45, pulse + 0.1) if fuse_lv > 0 else Color(1, 0.79, 0.24, pulse)
					draw_rect(Rect2(li * W / 3.0 + 6, 8 if enemy else H * 0.5, W / 3.0 - 12, H * 0.5 - 8), hl)
					if fuse_lv > 0:
						var ft := UI.title_font()
						_text(ft, g.L("Слияние", "Fuse"), Vector2(g.lane_x(li), H * 0.57), 26, Color("#fff6e3"))
						_text(ft, g.L("до ур. %d", "to Lv%d") % fuse_lv, Vector2(g.lane_x(li), H * 0.57 + 28), 22, Color("#fff6e3"))
		if G.phase != "battle":
			var f := UI.title_font()
			for li in 3:
				for side in ["p", "b"]:
					var b: Dictionary = G.lanes[li].buf[side]
					if b.sh > 0 or b.ha > 0:
						var s := ""
						if b.sh > 0: s += g.L("Щит", "Shield") + " +%d%% " % round(b.sh * 100)
						if b.ha > 0: s += g.L("Быстрее", "Fast") + " %d%%" % round(b.ha * 100)
						_text(f, s, Vector2(g.lane_x(li), H * 0.74 if side == "p" else H * 0.27), 20, Color("#fff6e3"))
			for li in 3:
				var p: float = g.lane_pow("p", li)
				var bb: float = g.lane_pow("b", li)
				var x: float = g.lane_x(li)
				draw_style_box(_pill_box(), Rect2(x - 62, H / 2 - 22, 124, 44))
				_text(f, "%.1f" % p, Vector2(x - 30, H / 2 + 9), 24, Color("#3aa8ff"))
				_text(f, "·", Vector2(x, H / 2 + 9), 24, Color("#fff6e3"))
				_text(f, "%.1f" % bb, Vector2(x + 30, H / 2 + 9), 24, Color("#ff4d6a"))
	var _pb: StyleBoxFlat
	func _pill_box() -> StyleBoxFlat:
		if _pb == null:
			_pb = StyleBoxFlat.new()
			_pb.bg_color = Color(0.16, 0.07, 0.03, 0.78)
			_pb.set_corner_radius_all(14)
		return _pb
	func _text(f: Font, s: String, pos: Vector2, sz: int, col: Color) -> void:
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_string(f, pos - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

class FxLayer extends Node2D:
	var game
	var under := false
	var dt := 0.0
	var cv := Cv.new()
	func _draw() -> void:
		var g = game
		if g.G.is_empty(): return
		var G: Dictionary = g.G
		var S: float = g.S
		var H: float = g.H
		cv.bind(self)
		var f := UI.title_font()
		if not under and G.phase == "battle":
			_bars(G, S)
		for fx in G.fx:
			var is_under: bool = fx.k == "dust"
			if is_under != under: continue
			fx.t -= dt
			var a := maxf(0.0, fx.t / fx.m)
			match fx.k:
				"ring":
					cv.begin(); cv.circle(fx.x, fx.y, (1.0 - a) * 60.0 * S + 8.0); cv.stroke(Color(fx.c, a), 4.0)
				"txt":
					var y: float = fx.y - (1.0 - a) * 24.0
					var sz := int(round(13 * S + 3)) * 2 / 2 + 8
					var w := f.get_string_size(fx.s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
					var al := minf(1.0, a * 2.0)
					draw_string_outline(f, Vector2(fx.x - w / 2, y), fx.s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 6, Color(Critters.INK, al))
					draw_string(f, Vector2(fx.x - w / 2, y), fx.s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(fx.c, al))
				"bit":
					fx.x += fx.vx * dt; fx.y += fx.vy * dt; fx.vy += 200 * dt
					fx.rot += dt * 8
					draw_set_transform(Vector2(fx.x, fx.y), fx.rot)
					draw_rect(Rect2(-3 * S * 0.8, -3 * S * 0.8, 6 * S * 0.8, 6 * S * 0.8), Color(fx.c, a))
					draw_set_transform(Vector2.ZERO)
				"arrow", "hex", "heal":
					var p := 1.0 - a
					var x: float = fx.x1 + (fx.x2 - fx.x1) * p
					var y: float = fx.y1 + (fx.y2 - fx.y1) * p
					if fx.k == "arrow":
						cv.begin(); cv.move(x, y); cv.line_to(x - (fx.x2 - fx.x1) * 0.12, y - (fx.y2 - fx.y1) * 0.12); cv.stroke(Color("#fff6e3"), 2.5 * S * 0.8)
					else:
						cv.begin(); cv.circle(x, y, 4 * S + 1); cv.fill(Color("#7dff6a") if fx.k == "hex" else Color("#ffc2ea"))
				"ball":
					var p := 1.0 - a
					var x: float = fx.x1 + (fx.x2 - fx.x1) * p
					var y: float = fx.y1 + (fx.y2 - fx.y1) * p - sin(p * PI) * 26 * S
					cv.begin(); cv.circle(x, y, 5 * S + 1); cv.fill(Color("#e0443e")); cv.stroke(Critters.INK, 2.0)
				"flash":
					cv.glow(fx.x2, fx.y2 - 6 * S, (14 + (1.0 - a) * 26) * S, Color(1, 1, 0.92), a)
					cv.glow(fx.x1, fx.y1 - 14 * S, 16 * S, Color(1, 1, 0.92), a)
				"laser":
					var lc := Color(0.55, 1.0, 0.9, a) if fx.side == "p" else Color(1.0, 0.45, 0.45, a)
					cv.begin(); cv.move(fx.x1, fx.y1 - 4 * S); cv.line_to(fx.x2, fx.y2 - 4 * S); cv.stroke(lc, 2.5 * S * 0.8)
				"bolt":
					var pts: Array = fx.pts
					for i in pts.size() - 1:
						Critters.zig(cv, pts[i].x, pts[i].y, pts[i + 1].x, pts[i + 1].y, 5, 12 * S, Color(0.75, 0.97, 1.0, a), 3.0)
				"shell":
					var p := 1.0 - a
					var x: float = fx.x1 + (fx.x2 - fx.x1) * p
					var y: float = fx.y1 + (fx.y2 - fx.y1) * p - sin(p * PI) * 50 * S
					if fx.get("pyro", false):
						cv.glow(x, y, 12 * S, Color(1, 0.75, 0.3), 0.9)
						cv.save(); cv.translate(x, y); cv.rotate(p * 14.0)
						cv.begin(); cv.round_rect(-3 * S, -7 * S, 6 * S, 14 * S, 2 * S); cv.fill(Color("#e0443e")); cv.stroke(Critters.INK, 2.0)
						cv.restore()
						continue
					for i in 3:
						cv.begin(); cv.circle(x - (fx.x2 - fx.x1) * 0.04 * i, y - (fx.y2 - fx.y1) * 0.04 * i, (5 + i * 3) * S)
						cv.stroke(Color(1, 0.69, 0.23, 1.0 - i * 0.3), 3.0)
				"dust":
					var p := 1.0 - a
					cv.begin(); cv.circle(fx.x, fx.y - p * 6, fx.s * (0.18 + p * 0.32)); cv.fill(Color(0.91, 0.79, 0.65, a * 0.55))
				"spark":
					var p := 1.0 - a
					var R: float = (10 + p * 16) * S * fx.s
					cv.begin()
					for i in 16:
						var an: float = fx.a + i / 16.0 * TAU
						var rr := R * 0.35 if i % 2 == 1 else R
						if i == 0: cv.move(fx.x + cos(an) * rr, fx.y + sin(an) * rr)
						else: cv.line_to(fx.x + cos(an) * rr, fx.y + sin(an) * rr)
					cv.close()
					cv.fill(Color(1, 1, 1, a)); cv.stroke(Color(fx.c, a), 3.0)
				"boom":
					cv.begin(); cv.circle(fx.x, fx.y, fx.R * (1.1 - a * 0.6)); cv.fill(Color(fx.get("c", Color(1, 0.62, 0.26)), a))
				"flag":
					var x: float = g.lane_x(fx.li)
					var lbl: String = g.L("Твоя", "Yours") if fx.res == "p" else (g.L("Их", "Theirs") if fx.res == "b" else g.L("Ровно", "Even"))
					var col := Color("#3aa8ff") if fx.res == "p" else (Color("#ff4d6a") if fx.res == "b" else Color("#888888"))
					var sb := StyleBoxFlat.new()
					sb.bg_color = Color(col, 0.92); sb.border_color = Critters.INK; sb.set_border_width_all(3); sb.set_corner_radius_all(12)
					draw_style_box(sb, Rect2(x - 70, H / 2 - 26, 140, 52))
					var w := f.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
					draw_string(f, Vector2(x - w / 2, H / 2 + 11), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#fff6e3"))
		G.fx = G.fx.filter(func(e): return e.t > 0)
		# death confetti belongs to the critter animation
		if not under and G.phase == "battle":
			for u in G.units:
				if not u.alive:
					var q: float = (G.t - u.deadT) / 1.0
					if q <= 1.0:
						Critters.fx(cv, u.id, u.lv, "death", q, g._time, u.x, u.y, u.r, u.side)
	func _bars(G: Dictionary, S: float) -> void:
		Critters.LW = 1.5
		for u in G.units:
			if not u.alive: continue
			var uy: float = u.y - u.hop
			if u.curse > 0:
				draw_circle(Vector2(u.x + u.r * 0.8, uy - u.r), 3 * S, Color(0.56, 0.44, 0.85, 0.8))
			if u.stun > 0:
				for i in 3:
					var a: float = G.t * 5.0 + i * TAU / 3.0
					Critters.star(cv, u.x + cos(a) * u.r * 0.7, uy - u.r * 1.55 + sin(a) * u.r * 0.18, 4.5 * S, 5, Color("#ffe14d"))
			if u.hp < u.max:
				var w: float = u.r * 2.0
				draw_rect(Rect2(u.x - w / 2 - 1, uy - u.r * 1.9 - 1, w + 2, 7), Critters.INK)
				draw_rect(Rect2(u.x - w / 2, uy - u.r * 1.9, w * maxf(0.0, u.hp / u.max), 5), Color("#3aa8ff") if u.side == "p" else Color("#ff4d6a"))

## Shown instead of the cards during a fight: who is ahead on each lane.
class LanePanel extends Control:
	var game
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var G: Dictionary = game.G
		if G.is_empty() or G.phase != "battle": return
		var f := UI.title_font()
		var gap := 10.0
		var w := (size.x - gap * 2.0) / 3.0
		var h := minf(size.y - 74.0, 250.0)
		for li in 3:
			var res = G.result[li]
			var bg := Color("#fff6e3")
			if res == "p": bg = Color("#bfe2ff")
			elif res == "b": bg = Color("#ffc9d1")
			elif res == "d": bg = Color("#d9cfc4")
			var r := Rect2(li * (w + gap), 4, w, h)
			draw_style_box(UI.box(bg, 16, 3, 6), r)
			var cx := r.position.x + w / 2.0
			_side(f, li, "b", r.position + Vector2(14, 16), w - 28.0)
			_side(f, li, "p", r.position + Vector2(14, h - 78.0), w - 28.0)
			var mid: String = game.L("Линия %d", "Lane %d") % (li + 1)
			var mc := Color("#5c2a10")
			if res == "p": mid = game.L("Твоя!", "Yours!"); mc = Color("#1557b8")
			elif res == "b": mid = game.L("Соперник", "Rival"); mc = Color("#b3122f")
			elif res == "d": mid = game.L("Ничья", "Draw")
			_mid(f, mid, Vector2(cx, r.position.y + h / 2.0 + 9), 26, mc)
		# time left until the rush, then its damage multiplier
		var y := h + 20.0
		var left: float = Battle.RUSH_T - G.t
		var k := clampf(G.t / Battle.RUSH_T, 0.0, 1.0)
		draw_style_box(_bar(Color(0.1, 0.05, 0.02, 0.3)), Rect2(0, y, size.x, 34))
		if k > 0.04: draw_style_box(_bar(Color("#ffc93c") if left > 0 else Color("#ff6a4d")), Rect2(0, y, size.x * k, 34))
		var s: String = game.L("До ускорения: %d с", "Rush in %d s") % ceili(left) if left > 0 else game.L("Ускорение! Урон ×%.1f", "Rush! Damage ×%.1f") % game.rush()
		_mid(f, s, Vector2(size.x / 2.0, y + 25), 22, Critters.INK)
	func _side(f: Font, li: int, side: String, at: Vector2, w: float) -> void:
		var hp := 0.0
		var mx := 0.0
		var alive := 0
		for u in game.G.units:
			if u.li != li or u.side != side or u.summon: continue
			mx += u.max
			if u.alive:
				hp += maxf(0.0, u.hp); alive += 1
		var col := Color("#3aa8ff") if side == "p" else Color("#ff4d6a")
		var txt: String = game.L("Бойцов: %d", "Fighters: %d") % alive
		draw_string(f, at + Vector2(0, 20), txt, HORIZONTAL_ALIGNMENT_LEFT, w, 20, Critters.INK)
		var by := at.y + 30.0
		draw_style_box(_bar(Color(0.1, 0.05, 0.02, 0.22)), Rect2(at.x, by, w, 22))
		var q := hp / mx if mx > 0.0 else 0.0
		if q > 0.0: draw_style_box(_bar(col), Rect2(at.x, by, maxf(14.0, w * q), 22))
	func _bar(c: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(8)
		return s
	func _mid(f: Font, s: String, at: Vector2, sz: int, c: Color) -> void:
		draw_string(f, at - Vector2(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x / 2.0, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

## Bouncing arrow of the first-match tips.
class TipArrow extends Control:
	var at := Vector2.ZERO
	var _t := 0.0
	func _process(d: float) -> void:
		if not visible: return
		_t += d
		queue_redraw()
	func _draw() -> void:
		var cv := Cv.new(self)
		cv.translate(at.x, at.y - 14.0 - absf(sin(_t * 4.0)) * 18.0)
		cv.begin(); cv.move(0, 0); cv.line_to(-26, -30); cv.line_to(-11, -30); cv.line_to(-11, -62); cv.line_to(11, -62); cv.line_to(11, -30); cv.line_to(26, -30); cv.close()
		cv.fill(Color("#ffc93c")); cv.stroke(Critters.INK, 5.0)

# ---------------- card in the draft tray ----------------
class Card extends Button:
	var data: Dictionary
	var sel := false
	var eye := false
	## The player already has this fighter somewhere, so the card can fuse.
	var fuses := false
	var view: CritterView
	func _ready() -> void:
		focus_mode = Control.FOCUS_NONE
		flat = true
		clip_contents = false
		var taken: bool = data.taken != ""
		var v := UI.vbox(0)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var art := Control.new()
		# leaves room for a two-line description under the name
		var extra := maxf(0.0, custom_minimum_size.y - 150.0)
		art.custom_minimum_size = Vector2(0, 60 + extra)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(art)
		var nm: String = Battle.unit_name(data.id) if data.kind == "u" else Battle.trick_name(data.id)
		var l := UI.label(nm, 22, Critters.INK, UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(l)
		var ds := UI.label(Battle.unit_text(data.id) if data.kind == "u" else Battle.trick_text(data.id), 16, Color("#5b5466"), UI.bold_font(), HORIZONTAL_ALIGNMENT_CENTER)
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# two lines fit the card; longer text would spill over the next row
		ds.max_lines_visible = 2
		ds.custom_minimum_size = Vector2(0, 48)
		ds.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		ds.add_theme_constant_override("line_spacing", -3)
		ds.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(ds)
		add_child(UI.margin(v, 6, 4, 6, 6))
		(get_child(0) as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		(get_child(0) as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		if data.kind == "u":
			view = CritterView.new()
			view.id = data.id; view.lv = data.lv; view.side = "p"; view.no_ring = true
			view.r = 22 + extra * 0.3
			art.add_child(view)
			art.resized.connect(func(): view.position = Vector2(art.size.x / 2, art.size.y * 0.48))
		else:
			var ic := TrickIcon.new()
			ic.id = data.id
			ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			art.add_child(ic)
		if taken:
			# only the card fades; the tag with who took it stays readable
			(get_child(0) as Control).modulate.a = 0.4
			scale = Vector2(0.94, 0.94)
		pivot_offset = size / 2
		resized.connect(func(): pivot_offset = size / 2)
		position.y += 20
	func _draw() -> void:
		var bg := Color("#ffe9b0") if data.kind == "t" else Color("#fff6e3")
		var fade := 0.4 if data.taken != "" else 1.0
		var sb := UI.box(Color(bg, fade), 14, 3, 6, Color(UI.INK, fade))
		var r := Rect2(Vector2.ZERO, size)
		if sel: r.position.y -= 10
		if sel or eye:
			var hl := StyleBoxFlat.new()
			hl.bg_color = Color("#ffc93c") if sel else Color("#ff4d6a")
			hl.set_corner_radius_all(18)
			draw_style_box(hl, r.grow(5))
		draw_style_box(sb, r)
		if data.lv > 1:
			var lb := UI.box(Color("#ffc93c"), 8, 2, 2)
			draw_style_box(lb, Rect2(size.x - 52, 6 + (r.position.y), 46, 28))
			var f := UI.title_font()
			draw_string(f, Vector2(size.x - 46, 28 + r.position.y), "Lv%d" % data.lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Critters.INK)
		if fuses:
			var cv := Cv.new(self)
			cv.translate(24, 28 + r.position.y)
			cv.begin(); cv.move(0, -13); cv.line_to(12, 1); cv.line_to(5, 1); cv.line_to(5, 12); cv.line_to(-5, 12); cv.line_to(-5, 1); cv.line_to(-12, 1); cv.close()
			cv.fill(Color("#5fd36a")); cv.stroke(Critters.INK, 2.5)
		if data.taken != "":
			var who: String = Save.L("Ты", "You") if data.taken == "p" else Save.L("Соперник", "Rival")
			var f2 := UI.title_font()
			var w := f2.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 18
			var tb := UI.box(Color("#3aa8ff") if data.taken == "p" else Color("#ff4d6a"), 8, 2, 2)
			draw_style_box(tb, Rect2(size.x / 2 - w / 2, -14, w, 30))
			draw_string(f2, Vector2(size.x / 2 - w / 2 + 9, 8), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Critters.INK)

class TrickIcon extends Control:
	var id := "clover"
	func _draw() -> void:
		var c := Cv.new(self)
		var r := minf(size.y * 0.34, size.x * 0.3)
		c.translate(size.x / 2, size.y * 0.5)
		var lw := maxf(1.5, r * 0.12)
		var ink := Critters.INK
		match id:
			"clover":
				for k in 4:
					c.save(); c.rotate(k * 1.571 + 0.785)
					c.begin(); c.circle(0, -0.45 * r, 0.38 * r); c.fill(Color("#4caf6a")); c.stroke(ink, lw)
					c.restore()
				c.begin(); c.move(0, 0); c.quad(0.3 * r, 0.6 * r, 0.1 * r, 1.0 * r); c.stroke(ink, lw)
			"sauce":
				c.begin(); c.round_rect(-0.4 * r, -0.4 * r, 0.8 * r, 1.25 * r, 0.25 * r); c.fill(Color("#e0443e")); c.stroke(ink, lw)
				c.fill_rect(-0.4 * r, -0.05 * r, 0.8 * r, 0.35 * r, Color("#fff6e3")); c.stroke_rect(-0.4 * r, -0.05 * r, 0.8 * r, 0.35 * r, ink, lw)
				c.begin(); c.round_rect(-0.15 * r, -0.85 * r, 0.3 * r, 0.45 * r, 0.08 * r); c.fill(Color("#2e2e38")); c.stroke(ink, lw)
			_:
				c.begin(); c.round_rect(-0.55 * r, -0.6 * r, 1.1 * r, 1.35 * r, 0.35 * r); c.fill(Color(0.67, 0.82, 1, 0.6)); c.stroke(ink, lw)
				c.fill_rect(-0.45 * r, -0.85 * r, 0.9 * r, 0.28 * r, Color("#8a6a4a")); c.stroke_rect(-0.45 * r, -0.85 * r, 0.9 * r, 0.28 * r, ink, lw)
				c.begin(); c.move(0.1 * r, -0.4 * r); c.line_to(-0.25 * r, 0.12 * r); c.line_to(0.05 * r, 0.1 * r); c.line_to(-0.1 * r, 0.55 * r); c.line_to(0.3 * r, -0.05 * r); c.line_to(0, -0.03 * r); c.close()
				c.fill(Color("#ffc93c")); c.stroke(ink, lw * 0.7)
