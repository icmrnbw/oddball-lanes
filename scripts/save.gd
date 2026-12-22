extends Node
## Player profile, economy and progression (autoload "Save").
## Everything is stored locally in user://save.json. When online play arrives
## this is the shape the server profile should mirror.

signal changed

const PATH := "user://save.json"
const VERSION := 1

## Arenas (leagues). Each unlocks a character when reached.
const ARENAS := [
	{"min": 0, "ru": "Гаражный коврик", "en": "Garage Mat", "felt": "#6b3a24", "unlock": ""},
	{"min": 100, "ru": "Школьный двор", "en": "Schoolyard", "felt": "#5d3a5c", "unlock": "tort"},
	{"min": 300, "ru": "Ночной рынок", "en": "Night Market", "felt": "#2f4a5e", "unlock": "witch"},
	{"min": 600, "ru": "Свалка роботов", "en": "Robot Junkyard", "felt": "#4a4f3a", "unlock": "cactus"},
	{"min": 1000, "ru": "Секретная лаборатория", "en": "Secret Lab", "felt": "#2e5a4a", "unlock": "moth"},
	{"min": 1500, "ru": "Неоновая крыша", "en": "Neon Rooftop", "felt": "#4b2a6a", "unlock": "courier"},
	{"min": 2200, "ru": "Байкерский бар", "en": "Biker Bar", "felt": "#5a3418", "unlock": "biker"},
	{"min": 3000, "ru": "Красная дорожка", "en": "Red Carpet", "felt": "#6a1f2a", "unlock": "paparazzi"},
	{"min": 3800, "ru": "Электроподстанция", "en": "Power Substation", "felt": "#575028", "unlock": "lineman"},
	{"min": 4700, "ru": "Спортзал", "en": "School Gym", "felt": "#2a5a7a", "unlock": "coach"},
	{"min": 5700, "ru": "Серверная", "en": "Server Room", "felt": "#1f2f4f", "unlock": "hacker"},
	{"min": 6800, "ru": "Фестиваль огней", "en": "Festival of Lights", "felt": "#5c2245", "unlock": "pyro"},
	{"min": 8000, "ru": "Арена легенд", "en": "Legends Arena", "felt": "#6a4a1a", "unlock": ""},
]
const STARTER := ["golem", "frog", "owl", "bees"]
const MAX_LEVEL := 10
## Coins and cards needed to go from level i+1 to i+2.
const UP_COINS := [20, 50, 100, 200, 400, 700, 1100, 1700, 2500]
const UP_CARDS := [2, 4, 8, 14, 24, 40, 60, 90, 130]
const UNLOCK_GEMS := 120
## League road: rewards at trophy milestones.
const ROAD := [
	{"at": 30, "coins": 50}, {"at": 60, "cards": 6}, {"at": 100, "gems": 20},
	{"at": 150, "coins": 120}, {"at": 220, "cards": 10}, {"at": 300, "gems": 30},
	{"at": 400, "coins": 250}, {"at": 500, "cards": 16}, {"at": 600, "gems": 40},
	{"at": 750, "coins": 400}, {"at": 900, "cards": 24}, {"at": 1000, "gems": 60},
	{"at": 1250, "coins": 700}, {"at": 1500, "cards": 40}, {"at": 1800, "gems": 80},
	{"at": 2200, "coins": 1200}, {"at": 2600, "cards": 60}, {"at": 3000, "gems": 150},
	{"at": 3400, "coins": 1500}, {"at": 3800, "cards": 80}, {"at": 4200, "gems": 100},
	{"at": 4700, "coins": 2000}, {"at": 5200, "cards": 100}, {"at": 5700, "gems": 150},
	{"at": 6200, "coins": 2600}, {"at": 6800, "cards": 130}, {"at": 7400, "gems": 200},
	{"at": 8000, "coins": 4000},
]
## Daily quest templates. Each day brings one of each category: gen (any
## match), unit (a fighter the player owns, rewards that fighter's cards) and
## hard (a challenge, rewards gems). ev is the event the game reports
## (defaults to id); see Battle._q() and record_match().
const QUEST_POOL := [
	{"id": "play3", "cat": "gen", "goal": 3, "coins": 60, "ru": "Сыграй 3 матча", "en": "Play 3 matches"},
	{"id": "win2", "cat": "gen", "goal": 2, "coins": 90, "ru": "Выиграй 2 матча", "en": "Win 2 matches"},
	{"id": "lanes6", "cat": "gen", "goal": 6, "coins": 70, "ru": "Выиграй 6 линий", "en": "Win 6 lanes"},
	{"id": "rounds8", "cat": "gen", "ev": "rounds", "goal": 8, "coins": 70, "ru": "Выиграй 8 раундов", "en": "Win 8 rounds"},
	{"id": "fuse", "cat": "gen", "goal": 4, "coins": 60, "ru": "Сделай 4 слияния", "en": "Fuse 4 times"},
	{"id": "tricks", "cat": "gen", "goal": 3, "coins": 50, "ru": "Сыграй 3 карты-трюка", "en": "Play 3 trick cards"},
	{"id": "kills25", "cat": "gen", "goal": 25, "coins": 80, "ru": "Победи 25 бойцов", "en": "Defeat 25 fighters"},
	{"id": "upgrade", "cat": "gen", "goal": 1, "coins": 60, "ru": "Улучши любого бойца", "en": "Upgrade any fighter"},
	{"id": "clover", "cat": "gen", "ev": "trick:clover", "goal": 2, "coins": 60, "ru": "Сыграй «Клевер» 2 раза", "en": "Play Lucky Clover twice"},
	{"id": "sauce", "cat": "gen", "ev": "trick:sauce", "goal": 2, "coins": 60, "ru": "Сыграй «Острый соус» 2 раза", "en": "Play Hot Sauce twice"},
	{"id": "jar", "cat": "gen", "ev": "trick:jar", "goal": 2, "coins": 60, "ru": "Сыграй «Банку молний» 2 раза", "en": "Play Thunder Jar twice"},
	{"id": "u_golem", "cat": "unit", "unit": "golem", "ev": "tank:golem", "goal": 2000, "coins": 80, "ru": "Патрульный: прими 2000 урона", "en": "Riot Cop: soak 2000 damage"},
	{"id": "u_frog", "cat": "unit", "unit": "frog", "ev": "kill:frog", "goal": 6, "coins": 80, "ru": "Ронин-2000: победи 6 бойцов", "en": "Ronin-2000: defeat 6 fighters"},
	{"id": "u_owl", "cat": "unit", "unit": "owl", "ev": "kill:owl", "goal": 6, "coins": 80, "ru": "Стрелок пустоши: победи 6 бойцов", "en": "Wasteland Gunner: defeat 6 fighters"},
	{"id": "u_tort", "cat": "unit", "unit": "tort", "ev": "splash", "goal": 35, "coins": 80, "ru": "Панк с усилителем: задень звуком 35 врагов", "en": "Amp Punk: hit 35 foes with sound"},
	{"id": "u_witch", "cat": "unit", "unit": "witch", "ev": "heal", "goal": 2000, "coins": 80, "ru": "Кристальная гуру: вылечи 2000 здоровья", "en": "Crystal Guru: heal 2000 health"},
	{"id": "u_bees", "cat": "unit", "unit": "bees", "ev": "kill:bees", "goal": 5, "coins": 80, "ru": "Зомби-хулиганы: победи 5 бойцов", "en": "Zombie Bullies: defeat 5 fighters"},
	{"id": "u_cactus", "cat": "unit", "unit": "cactus", "ev": "kill:cactus", "goal": 4, "coins": 80, "ru": "Робот-автомат: победи 4 бойцов", "en": "Vending Bot: defeat 4 fighters"},
	{"id": "u_moth", "cat": "unit", "unit": "moth", "ev": "curse", "goal": 12, "coins": 80, "ru": "Безумный учёный: прокляни 12 врагов", "en": "Mad Scientist: curse 12 foes"},
	{"id": "u_courier", "cat": "unit", "unit": "courier", "ev": "leap", "goal": 7, "coins": 80, "ru": "Курьер-паркурщик: сделай 7 прыжков в тыл", "en": "Parkour Courier: make 7 backline leaps"},
	{"id": "u_biker", "cat": "unit", "unit": "biker", "ev": "ram", "goal": 8, "coins": 80, "ru": "Байкер: протарань 8 врагов", "en": "Biker: ram 8 foes"},
	{"id": "u_hacker", "cat": "unit", "unit": "hacker", "ev": "drone", "goal": 25, "coins": 80, "ru": "Хакер: запусти 25 дронов", "en": "Hacker: launch 25 drones"},
	{"id": "u_coach", "cat": "unit", "unit": "coach", "ev": "lane:coach", "goal": 4, "coins": 80, "ru": "Физрук: выиграй 4 линии", "en": "Gym Coach: win 4 lanes"},
	{"id": "u_paparazzi", "cat": "unit", "unit": "paparazzi", "ev": "stun", "goal": 30, "coins": 80, "ru": "Папарацци: оглуши 30 врагов", "en": "Paparazzo: stun 30 foes"},
	{"id": "u_lineman", "cat": "unit", "unit": "lineman", "ev": "zap", "goal": 65, "coins": 80, "ru": "Электрик: порази молнией 65 врагов", "en": "Lineman: zap 65 foes"},
	{"id": "u_pyro", "cat": "unit", "unit": "pyro", "ev": "blast", "goal": 35, "coins": 80, "ru": "Дед-пиротехник: задень взрывами 35 врагов", "en": "Fireworks Gramps: blast 35 foes"},
	{"id": "fuse3", "cat": "hard", "goal": 1, "gems": 10, "ru": "Сделай бойца 3-го уровня", "en": "Fuse a fighter to Lv3"},
	{"id": "sweep", "cat": "hard", "goal": 1, "gems": 15, "ru": "Выиграй раунд всухую (3 линии)", "en": "Sweep a round (3 lanes)"},
	{"id": "flawless", "cat": "hard", "goal": 1, "gems": 20, "ru": "Выиграй матч, не потеряв ни одного сердца", "en": "Win a match without losing a heart"},
	{"id": "comeback", "cat": "hard", "goal": 1, "gems": 15, "ru": "Выиграй матч, проиграв первый раунд", "en": "Win a match after losing round 1"},
	{"id": "streak2", "cat": "hard", "goal": 2, "gems": 15, "ru": "Выиграй 2 матча подряд", "en": "Win 2 matches in a row"},
	{"id": "full4", "cat": "hard", "goal": 1, "gems": 10, "ru": "Выиграй линию, где у тебя 4 бойца", "en": "Win a lane with 4 fighters in it"},
	{"id": "lv3pair", "cat": "hard", "goal": 1, "gems": 15, "ru": "Выведи в бой сразу двух бойцов 3-го уровня", "en": "Field two Lv3 fighters in one round"},
	{"id": "solo", "cat": "hard", "goal": 1, "gems": 15, "ru": "Выиграй линию одним бойцом против двух и больше", "en": "Win a lane with one fighter against two or more"},
]
const QUEST_CATS := ["gen", "unit", "hard"]
## Cards of its own fighter that a fighter quest gives.
const QUEST_UNIT_CARDS := 4
## Weekly chest: points per claimed quest, by category, and the three chests.
const WEEK_PTS := {"gen": 10, "unit": 15, "hard": 25}
const WEEK_CHESTS := [{"at": 60, "coins": 250}, {"at": 150, "cards": 25}, {"at": 260, "gems": 40, "coins": 500}]
const REROLL_GEMS := 10

var d: Dictionary = {}

func _ready() -> void:
	load_game()
	refresh_daily()

func default_data() -> Dictionary:
	var units := {}
	for id in Critters.IDS:
		units[id] = {"unlocked": STARTER.has(id), "level": 1, "cards": 0}
	return {
		"v": VERSION,
		"name": ("Игрок%d" if _default_lang() == "ru" else "Player%d") % (1000 + randi() % 9000),
		"avatar": "golem",
		"frame": 0,
		"trophies": 0, "best": 0,
		"coins": 100, "gems": 20,
		"units": units,
		"stats": {"games": 0, "wins": 0, "losses": 0, "draws": 0, "sweeps": 0, "kills": 0, "lanes": 0, "fuses": 0},
		"history": [],
		"road": [],
		"quests": [], "quest_day": "", "rerolls": 0, "streak": 0,
		"week": "", "week_pts": 0, "week_claimed": [],
		"shop_day": "", "shop": [], "gift_day": "",
		"settings": {"sfx": true, "music": true, "haptics": true, "speed": 1, "lang": _default_lang()},
		"tutorial": true,
	}

func _default_lang() -> String:
	return "ru" if OS.get_locale_language() in ["ru", "uk", "be", "kk"] else "en"

func load_game() -> void:
	d = default_data()
	# the .tmp copy only matters if the app died between writing it and the rename
	for path in [PATH, PATH + ".tmp"]:
		if not FileAccess.file_exists(path): continue
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null: continue
		var j = JSON.parse_string(f.get_as_text())
		if j is Dictionary and j.has("units"):
			_merge(d, j)
			break
	d.road = d.road.map(func(x): return int(x))
	d.week_claimed = d.week_claimed.map(func(x): return int(x))
	# quests whose template is gone (or a broken entry) get a fresh day
	if d.quests.any(func(q): return not (q is Dictionary) or quest_def(str(q.get("id", ""))).is_empty()):
		d.quest_day = ""
	# saves from before the weekly chest: today's quests switch to the new set
	# at once, paying out any finished quest that was not claimed yet
	elif str(d.week) == "" and not d.quests.is_empty():
		for q in d.quests:
			if q.get("done", false) and not q.get("claimed", false):
				var r := quest_reward(q)
				add(r.coins, r.gems)
		d.quest_day = ""
	for id in Critters.IDS:
		if not (d.units.get(id) is Dictionary):
			d.units[id] = {"unlocked": false, "level": 1, "cards": 0}
	for id in STARTER:
		d.units[id].unlocked = true
	if not Critters.IDS.has(str(d.avatar)):
		d.avatar = "golem"
	# fighters of arenas already reached (new fighters can land on old arenas)
	_sync_unlocks()

## Unlocks every fighter whose arena the player has reached at least once.
func _sync_unlocks() -> Array:
	var out := []
	for i in range(1, arena_index(int(d.best)) + 1):
		var u: String = ARENAS[i].unlock
		if u != "" and d.units.has(u) and not d.units[u].unlocked:
			d.units[u].unlocked = true
			out.append(u)
	return out

func _merge(base: Dictionary, src: Dictionary) -> void:
	for k in src:
		if base.has(k) and base[k] is Dictionary and src[k] is Dictionary:
			_merge(base[k], src[k])
		else:
			base[k] = src[k]

func save_game() -> void:
	# write a temp file and rename it, so a crash mid-write never eats the save
	var tmp := PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f:
		var ok := f.store_string(JSON.stringify(d))
		f.close()
		if ok:
			DirAccess.rename_absolute(tmp, PATH)
	changed.emit()

## Starts over; language, sound and the other settings stay as they are.
func reset() -> void:
	var keep: Dictionary = d.settings
	d = default_data()
	d.settings = keep
	refresh_daily()
	save_game()

# ---------------- helpers ----------------
func lang() -> String:
	return d.settings.lang

func L(ru: String, en: String) -> String:
	return ru if d.settings.lang == "ru" else en

func setting(k: String):
	return d.settings.get(k)

func set_setting(k: String, v) -> void:
	d.settings[k] = v
	save_game()

func arena_index(tr: int = -1) -> int:
	if tr < 0: tr = int(d.trophies)
	var idx := 0
	for i in ARENAS.size():
		if tr >= ARENAS[i].min: idx = i
	return idx

func arena_name(i: int) -> String:
	return ARENAS[i][lang()]

func unlocked() -> Array:
	var out := []
	for id in Critters.IDS:
		if d.units[id].unlocked: out.append(id)
	return out

func unit_level(id: String) -> int:
	return int(d.units[id].level)

## Stat multiplier from upgrades: +8% hp and damage per level.
static func level_mult(level: int) -> float:
	return 1.0 + 0.08 * (level - 1)

func upgrade_cost(id: String) -> Dictionary:
	var lv := unit_level(id)
	if lv >= MAX_LEVEL:
		return {}
	return {"coins": UP_COINS[lv - 1], "cards": UP_CARDS[lv - 1]}

func can_upgrade(id: String) -> bool:
	var c := upgrade_cost(id)
	if c.is_empty() or not d.units[id].unlocked: return false
	return int(d.coins) >= c.coins and int(d.units[id].cards) >= c.cards

func upgrade(id: String) -> bool:
	if not can_upgrade(id): return false
	var c := upgrade_cost(id)
	d.coins = int(d.coins) - c.coins
	d.units[id].cards = int(d.units[id].cards) - c.cards
	d.units[id].level = unit_level(id) + 1
	quest_event("upgrade")
	save_game()
	return true

func unlock(id: String) -> void:
	d.units[id].unlocked = true
	save_game()

func add(coins: int = 0, gems: int = 0) -> void:
	d.coins = int(d.coins) + coins
	d.gems = int(d.gems) + gems

## Unlocked fighters that can still be upgraded (all unlocked ones once every
## one of them is at the top level): new cards go only to these.
func card_pool() -> Array:
	var all := unlocked()
	var open := all.filter(func(id): return unit_level(id) < MAX_LEVEL)
	return open if not open.is_empty() else all

## How many fighters can be upgraded right now.
func upgradable() -> int:
	return unlocked().filter(func(id): return can_upgrade(id)).size()

## Gives n cards spread over random unlocked characters. Returns {id: count}.
func give_cards(n: int) -> Dictionary:
	var pool := card_pool()
	var out := {}
	if pool.is_empty():
		return out
	for i in n:
		var id: String = pool[randi() % pool.size()]
		out[id] = out.get(id, 0) + 1
		d.units[id].cards = int(d.units[id].cards) + 1
	return out

# ---------------- daily: quests, shop, gift ----------------
func today() -> String:
	var t := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [t.year, t.month, t.day]

## New quests and shop offers once per day. Returns true when anything changed.
func refresh_daily() -> bool:
	var day := today()
	var dirty := false
	if d.quest_day != day:
		d.quest_day = day
		d.rerolls = 0
		d.quests = []
		for cat in QUEST_CATS:
			var t := _pick_quest(cat)
			if not t.is_empty():
				d.quests.append({"id": t.id, "p": 0, "done": false, "claimed": false})
		dirty = true
	if d.week != week_id():
		d.week = week_id()
		d.week_pts = 0
		d.week_claimed = []
		dirty = true
	if d.shop_day != day:
		d.shop_day = day
		var ids := card_pool()
		ids.shuffle()
		d.shop = []
		for id in ids.slice(0, 3):
			d.shop.append(_offer(id))
		dirty = true
	else:
		# older builds offered fighters the player could not use yet
		var offered: Array = d.shop.map(func(o): return o.id)
		for i in d.shop.size():
			var o: Dictionary = d.shop[i]
			if o.bought or not d.units.has(o.id) or d.units[o.id].unlocked: continue
			var ids := unlocked().filter(func(x): return not offered.has(x))
			if ids.is_empty(): continue
			var id: String = ids[randi() % ids.size()]
			d.shop[i] = _offer(id)
			offered.append(id)
			dirty = true
	if dirty:
		save_game()
	return dirty

func _offer(id: String) -> Dictionary:
	return {"id": id, "cards": 5 + randi() % 6, "price": 60 + randi() % 5 * 20, "bought": false}

## Monday of this week, as the key of the weekly chest.
func week_id() -> String:
	var t := Time.get_datetime_dict_from_system()
	var u := Time.get_unix_time_from_datetime_dict({"year": t.year, "month": t.month, "day": t.day, "hour": 12, "minute": 0, "second": 0})
	var back := (int(t.weekday) + 6) % 7
	return Time.get_date_string_from_unix_time(u - back * 86400)

func quest_def(id: String) -> Dictionary:
	for q in QUEST_POOL:
		if q.id == id: return q
	return {}

func quest_text(q: Dictionary) -> String:
	return quest_def(q.id).get(lang(), "")

## What claiming the quest gives (coins, gems and, for fighter quests, cards).
func quest_reward(q: Dictionary) -> Dictionary:
	var def := quest_def(q.id)
	var r := {"coins": int(def.get("coins", 0)), "gems": int(def.get("gems", 0))}
	if def.has("unit"): r.cards = {def.unit: QUEST_UNIT_CARDS}
	return r

## A template of the category that is not on today's list; fighter quests only
## for fighters the player owns.
func _pick_quest(cat: String) -> Dictionary:
	var taken: Array = d.quests.map(func(q): return q.id)
	var opts := QUEST_POOL.filter(func(t): return t.cat == cat and not taken.has(t.id) and (not t.has("unit") or d.units[t.unit].unlocked))
	if opts.is_empty(): return {}
	return opts[randi() % opts.size()]

func quest_event(ev: String, n: int = 1) -> void:
	if n <= 0: return
	for q in d.quests:
		var def := quest_def(q.id)
		if def.get("ev", def.get("id")) == ev and not q.done:
			q.p = mini(int(def.goal), int(q.p) + n)
			if q.p >= int(def.goal): q.done = true

## Progress that has to come in one go ("in a row") starts over.
func quest_reset(ev: String) -> void:
	for q in d.quests:
		var def := quest_def(q.id)
		if def.get("ev", def.get("id")) == ev and not q.done: q.p = 0

## Fighters named by today's open quests (the match roster always has them).
func quest_units() -> Array:
	var out := []
	for q in d.quests:
		var def := quest_def(q.id)
		if def.has("unit") and not q.done: out.append(def.unit)
	return out

func claim_quest(i: int) -> Dictionary:
	if i < 0 or i >= d.quests.size(): return {}
	var q: Dictionary = d.quests[i]
	if not q.done or q.claimed: return {}
	q.claimed = true
	var r := quest_reward(q)
	add(r.coins, r.gems)
	for id in r.get("cards", {}):
		d.units[id].cards = int(d.units[id].cards) + int(r.cards[id])
	d.week_pts = int(d.week_pts) + int(WEEK_PTS.get(quest_def(q.id).cat, 10))
	save_game()
	return r

## The first swap each day is free, later ones cost gems.
func reroll_cost() -> int:
	return 0 if int(d.rerolls) == 0 else REROLL_GEMS

func can_reroll(i: int) -> bool:
	if i < 0 or i >= d.quests.size(): return false
	var q: Dictionary = d.quests[i]
	if q.done or q.claimed: return false
	if int(d.gems) < reroll_cost(): return false
	return not _pick_quest(quest_def(q.id).cat).is_empty()

## Swaps an unfinished quest for another of the same kind.
func reroll_quest(i: int) -> bool:
	if not can_reroll(i): return false
	var t := _pick_quest(quest_def(d.quests[i].id).cat)
	add(0, -reroll_cost())
	d.rerolls = int(d.rerolls) + 1
	d.quests[i] = {"id": t.id, "p": 0, "done": false, "claimed": false}
	save_game()
	return true

func week_chest_ready(i: int) -> bool:
	return int(d.week_pts) >= int(WEEK_CHESTS[i].at) and not d.week_claimed.has(i)

func claim_week_chest(i: int) -> Dictionary:
	if not week_chest_ready(i): return {}
	var c: Dictionary = WEEK_CHESTS[i]
	d.week_claimed.append(i)
	add(int(c.get("coins", 0)), int(c.get("gems", 0)))
	var r := {"coins": int(c.get("coins", 0)), "gems": int(c.get("gems", 0))}
	if c.has("cards"): r.cards = give_cards(int(c.cards))
	save_game()
	return r

func gift_ready() -> bool:
	return d.gift_day != today()

func claim_gift() -> Dictionary:
	if not gift_ready(): return {}
	d.gift_day = today()
	var coins := 30 + arena_index() * 10
	add(coins)
	var cards := give_cards(3)
	save_game()
	return {"coins": coins, "cards": cards}

func road_claimable(i: int) -> bool:
	return int(d.best) >= ROAD[i].at and not d.road.has(i)

func claim_road(i: int) -> Dictionary:
	if not road_claimable(i): return {}
	d.road.append(i)
	var r: Dictionary = ROAD[i]
	add(int(r.get("coins", 0)), int(r.get("gems", 0)))
	var cards := {}
	if r.has("cards"): cards = give_cards(int(r.cards))
	save_game()
	return {"coins": r.get("coins", 0), "gems": r.get("gems", 0), "cards": cards}

# ---------------- match results ----------------
## result: "win" | "loss" | "draw". Returns a summary for the result screen.
func record_match(result: String, opp: Dictionary, rounds: int, info: Dictionary) -> Dictionary:
	var before := int(d.trophies)
	var a0 := arena_index()
	var dt := 0
	var coins := 0
	var cards := {}
	match result:
		"win":
			dt = 28 + randi() % 5
			coins = 20 + a0 * 6
			cards = give_cards(2 + a0)
			d.stats.wins = int(d.stats.wins) + 1
			quest_event("win2")
			d.streak = int(d.streak) + 1
			quest_event("streak2")
		"loss":
			dt = -(16 + randi() % 5)
			coins = 5 + a0 * 2
			d.stats.losses = int(d.stats.losses) + 1
			d.streak = 0
			quest_reset("streak2")
		_:
			coins = 10 + a0 * 3
			d.stats.draws = int(d.stats.draws) + 1
			d.streak = 0
			quest_reset("streak2")
	d.trophies = maxi(0, before + dt)
	dt = int(d.trophies) - before
	d.best = maxi(int(d.best), int(d.trophies))
	add(coins)
	d.stats.games = int(d.stats.games) + 1
	quest_event("play3")
	var a1 := arena_index()
	var new_units := _sync_unlocks()
	d.history.push_front({"res": result, "opp": opp.name, "opp_tr": opp.trophies, "dt": dt, "rounds": rounds, "date": today(), "hp": info.get("hearts", [0, 0])})
	if d.history.size() > 30: d.history.resize(30)
	save_game()
	return {"dt": dt, "coins": coins, "cards": cards, "arena_up": a1 > a0, "arena": a1, "new_units": new_units, "before": before}
