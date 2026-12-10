class_name SearchScreen
extends Screen
## Fake matchmaking: rolls through names for a few seconds, then reveals a bot
## whose trophies are close to the player's. Swap this for a real queue later.

const FIRST := ["Neon", "Kot", "Mega", "Pixel", "Turbo", "Shadow", "Lucky", "Mister", "Captain", "Baron", "Doc", "Zombie", "Robo", "Ninja", "Punk", "Crystal", "Atom", "Disco", "Hyper", "Wild"]
const SECOND := ["Fox", "Bear", "Taco", "Byte", "Rider", "Volt", "Panda", "Ghost", "King", "Wolf", "Llama", "Spark", "Goose", "Bandit", "Noodle", "Rocket", "Moth", "Toast", "Shark", "Comet"]
const RU := ["Вася", "Кибер", "Ёжик", "Барон", "Танкист", "Сокол", "Мегабит", "Пельмень", "Шустрик", "Гроза", "Котлета", "Робокоп", "Ниндзя", "Панк"]

var opp := {}
var name_lbl: Label
var tr_lbl: Label
var status: Label
var avatar
var spinner: Control
var _t := 0.0
var _roll := 0.0
var _found := false
var _dur := 0.0
var cancel: Button

static func make_name() -> String:
	if randf() < 0.3:
		return RU[randi() % RU.size()] + str(randi() % 100)
	var n: String = FIRST[randi() % FIRST.size()] + SECOND[randi() % SECOND.size()]
	if randf() < 0.5: n += str(randi() % 1000)
	return n

static func make_opponent() -> Dictionary:
	var tr := int(Save.d.trophies)
	var ot := maxi(0, tr + randi_range(-60, 60))
	var my_avg := 0.0
	var ids := Save.unlocked()
	for id in ids: my_avg += Save.unit_level(id)
	my_avg /= maxf(1.0, ids.size())
	var levels := {}
	for id in Critters.IDS:
		levels[id] = clampi(int(round(my_avg + randf_range(-0.8, 0.8))), 1, Save.MAX_LEVEL)
	# skill grows with trophies, with some spread
	var skill := clampf(0.2 + ot / 2500.0 + randf_range(-0.15, 0.15), 0.05, 0.95)
	return {"name": make_name(), "trophies": ot, "avatar": Critters.IDS[randi() % Critters.IDS.size()], "frame": randi() % 6, "levels": levels, "skill": skill}

func build() -> void:
	opp = make_opponent()
	_dur = randf_range(2.2, 4.2)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var v := UI.vbox(24)
	v.custom_minimum_size = Vector2(560, 0)
	status = UI.outlined(L("Поиск соперника…", "Finding opponent…"), 52)
	v.add_child(status)
	var card := UI.panel()
	var cv := UI.vbox(10)
	avatar = preload("res://scripts/main.gd").AvatarView.new()
	avatar.custom_minimum_size = Vector2(220, 220)
	avatar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cv.add_child(avatar)
	name_lbl = UI.title("???", 46)
	cv.add_child(name_lbl)
	tr_lbl = UI.label("", 30, UI.MUTE, UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER)
	cv.add_child(tr_lbl)
	card.add_child(cv)
	v.add_child(card)
	var ai := Save.arena_index()
	var av := UI.vbox(0)
	av.alignment = BoxContainer.ALIGNMENT_CENTER
	av.custom_minimum_size = Vector2(0, 100)
	av.add_child(UI.label(L("Арена %d", "Arena %d") % (ai + 1), 22, Color("#f3d2b8"), UI.title_font(), HORIZONTAL_ALIGNMENT_CENTER))
	av.add_child(UI.outlined(Save.arena_name(ai), 40))
	v.add_child(ArenaArt.panel(ai, av, 0.3))
	# bake the match board while the search runs (size of the last match)
	if ArenaArt.last_board != Vector2.ZERO:
		ArenaArt.bake(self, ai, ArenaArt.last_board, ArenaArt.last_scale, false, func(_t): pass)
	cancel = UI.button(L("Отмена", "Cancel"), Color("#f2efe6"), 30, 80)
	cancel.pressed.connect(func(): main.go("home"))
	v.add_child(cancel)
	center.add_child(v)

func _process(delta: float) -> void:
	_t += delta
	if _found:
		return
	_roll -= delta
	if _roll <= 0:
		_roll = 0.09 + _t * 0.03
		name_lbl.text = make_name()
		tr_lbl.text = "%d" % maxi(0, int(Save.d.trophies) + randi_range(-200, 200))
		avatar.id = Critters.IDS[randi() % Critters.IDS.size()]
		avatar.frame = randi() % 6
		avatar.queue_redraw()
		Sfx.play("tick")
	status.text = L("Поиск соперника", "Finding opponent") + ".".repeat(1 + int(_t * 3) % 3)
	if _t >= _dur:
		_found = true
		name_lbl.text = opp.name
		tr_lbl.text = L("%d кубков", "%d trophies") % opp.trophies
		avatar.id = opp.avatar
		avatar.frame = opp.frame
		avatar.queue_redraw()
		status.text = L("Соперник найден!", "Opponent found!")
		cancel.visible = false
		Sfx.play("found")
		var tw := create_tween()
		name_lbl.pivot_offset = name_lbl.size / 2
		tw.tween_property(name_lbl, "scale", Vector2(1.2, 1.2), 0.12)
		tw.tween_property(name_lbl, "scale", Vector2.ONE, 0.18)
		tw.tween_interval(1.3)
		tw.tween_callback(func(): main.go("battle", opp))
