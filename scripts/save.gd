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
const QUEST_POOL := [
	{"id": "play3", "goal": 3, "coins": 60, "ru": "Сыграй 3 матча", "en": "Play 3 matches"},
	{"id": "win2", "goal": 2, "coins": 90, "ru": "Выиграй 2 матча", "en": "Win 2 matches"},
	{"id": "lanes6", "goal": 6, "coins": 70, "ru": "Выиграй 6 линий", "en": "Win 6 lanes"},
	{"id": "fuse3", "goal": 1, "gems": 10, "ru": "Сделай бойца 3-го уровня", "en": "Fuse a fighter to Lv3"},
	{"id": "fuse", "goal": 4, "coins": 60, "ru": "Сделай 4 слияния", "en": "Fuse 4 times"},
	{"id": "tricks", "goal": 3, "coins": 50, "ru": "Сыграй 3 карты-трюка", "en": "Play 3 trick cards"},
	{"id": "sweep", "goal": 1, "gems": 15, "ru": "Выиграй раунд всухую (3 линии)", "en": "Sweep a round (3 lanes)"},
	{"id": "kills25", "goal": 25, "coins": 80, "ru": "Победи 25 бойцов", "en": "Defeat 25 fighters"},
]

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
		"quests": [], "quest_day": "",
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

func reset() -> void:
	d = default_data()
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
	save_game()
	return true

func unlock(id: String) -> void:
	d.units[id].unlocked = true
	save_game()

func add(coins: int = 0, gems: int = 0) -> void:
	d.coins = int(d.coins) + coins
	d.gems = int(d.gems) + gems

## Gives n cards spread over random unlocked characters. Returns {id: count}.
func give_cards(n: int) -> Dictionary:
	var pool := unlocked()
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
		var pool := QUEST_POOL.duplicate()
		pool.shuffle()
		d.quests = []
		for q in pool.slice(0, 3):
			d.quests.append({"id": q.id, "p": 0, "done": false, "claimed": false})
		dirty = true
	if d.shop_day != day:
		d.shop_day = day
		var ids := unlocked()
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

func quest_def(id: String) -> Dictionary:
	for q in QUEST_POOL:
		if q.id == id: return q
	return {}

func quest_event(id: String, n: int = 1) -> void:
	for q in d.quests:
		if q.id == id and not q.done:
			var def := quest_def(id)
			q.p = mini(int(def.goal), int(q.p) + n)
			if q.p >= def.goal: q.done = true

func claim_quest(i: int) -> Dictionary:
	var q: Dictionary = d.quests[i]
	if not q.done or q.claimed: return {}
	q.claimed = true
	var def := quest_def(q.id)
	add(int(def.get("coins", 0)), int(def.get("gems", 0)))
	save_game()
	return def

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
		"loss":
			dt = -(16 + randi() % 5)
			coins = 5 + a0 * 2
			d.stats.losses = int(d.stats.losses) + 1
		_:
			coins = 10 + a0 * 3
			d.stats.draws = int(d.stats.draws) + 1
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
