extends Node
## Sound effects and music (autoload "Sfx").
## Sounds are synthesized offline by tools/audio/sfx.py and music.py into
## res://audio/<name>.ogg; a few tiny generated tones stand in if a file is missing.

const SOUNDS := ["tap", "pick", "place", "tick", "found", "coin", "whoosh", "fuse", "chest", "arena",
	"round_win", "round_lose", "win", "lose", "hit", "hit_heavy", "pop", "boom", "zap",
	"baton", "slash", "punch", "clang", "lock", "crash", "shot", "goo", "amp", "wub", "heal",
	"whistle", "ball", "flash", "beep", "drone", "rev", "crackle"]
## Jingles and interface sounds keep their pitch; hits get a little variety.
const STEADY := ["tap", "pick", "tick", "found", "coin", "fuse", "chest", "arena", "round_win", "round_lose", "win", "lose", "heal"]
## Jingles duck the music while they play (seconds).
const DUCK := {"round_win": 1.6, "round_lose": 1.9, "win": 3.0, "lose": 3.0, "arena": 3.0, "chest": 1.2, "fuse": 0.8}
const MUSIC_DB := -9.0
const RATE := 22050
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}
var _music: Array[AudioStreamPlayer] = []
var _tracks := {}
var _track := ""
var _cur := 0
var _duck := 0.0
var _duck_k := 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.volume_db = -80.0
		add_child(m)
		_music.append(m)
	for k in SOUNDS:
		var path := "res://audio/%s.ogg" % k
		if ResourceLoader.exists(path):
			_streams[k] = load(path)
	var fallback := {
		"tap": func(): return _tone(880, 0.05, 0.25, "square", 0.0),
		"pick": func(): return _tone(660, 0.07, 0.3, "tri", 1.4),
		"place": func(): return _tone(300, 0.12, 0.4, "tri", -0.5),
		"hit": func(): return _noise(0.07, 0.35, 1800),
		"coin": func(): return _tone(988, 0.12, 0.3, "tri", 0.3),
	}
	for k in fallback:
		if not _streams.has(k): _streams[k] = fallback[k].call()
	for t in ["menu", "battle"]:
		var path := "res://audio/music_%s.ogg" % t
		if ResourceLoader.exists(path):
			var s = load(path)
			if s is AudioStreamOggVorbis: s.loop = true
			_tracks[t] = s

func play(name: String) -> void:
	if not Save.setting("sfx"):
		return
	if DUCK.has(name):
		duck(DUCK[name])
	var now := Time.get_ticks_msec()
	if now - int(_last.get(name, 0)) < 45:
		return
	_last[name] = now
	var s = _streams.get(name)
	if s == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = s
	p.pitch_scale = 1.0 if name in STEADY else randf_range(0.94, 1.06)
	p.play()

func _exit_tree() -> void:
	for p in _players + _music:
		p.stop()
		p.stream = null
	_streams.clear()
	_tracks.clear()

## Switches the music to a track ("menu", "battle", or "" for silence) with a crossfade.
func music(track: String) -> void:
	if Save.setting("music") == false or not _tracks.has(track):
		track = ""
	if track == _track:
		return
	_track = track
	if track == "":
		return
	_cur = 1 - _cur
	var m := _music[_cur]
	m.stream = _tracks[track]
	m.volume_db = -40.0
	m.play()

## Lowers the music for a while, so a jingle can be heard.
func duck(sec: float) -> void:
	_duck = maxf(_duck, sec)

func _process(delta: float) -> void:
	if _duck > 0.0:
		_duck -= delta
	var want_k := 0.22 if _duck > 0.0 else 1.0
	_duck_k = move_toward(_duck_k, want_k, delta * (4.0 if want_k < _duck_k else 0.8))
	for i in _music.size():
		var m := _music[i]
		var on: bool = i == _cur and _track != ""
		var target := (MUSIC_DB + linear_to_db(maxf(_duck_k, 0.001))) if on else -60.0
		if not m.playing:
			continue
		# fade in over ~1 s, fade out over ~0.6 s
		m.volume_db = move_toward(m.volume_db, target, delta * (30.0 if on else 60.0))
		if not on and m.volume_db <= -59.0:
			m.stop()

func _wav(data: PackedFloat32Array) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(data.size() * 2)
	for i in data.size():
		b.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = b
	return w

func _tone(freq: float, dur: float, vol: float, wave: String, slide: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var d := PackedFloat32Array()
	d.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		var f := freq * (1.0 + slide * t)
		ph += f / RATE
		var x := 0.0
		match wave:
			"square": x = 1.0 if fmod(ph, 1.0) < 0.5 else -1.0
			"tri": x = 4.0 * absf(fmod(ph, 1.0) - 0.5) - 1.0
			_: x = sin(ph * TAU)
		d[i] = x * vol * pow(1.0 - t, 2.0) * minf(1.0, t * 40.0)
	return _wav(d)

func _noise(dur: float, vol: float, cutoff: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var d := PackedFloat32Array()
	d.resize(n)
	var y := 0.0
	var k := clampf(cutoff / RATE * 6.28, 0.01, 1.0)
	for i in n:
		var t := float(i) / n
		y += (randf_range(-1, 1) - y) * k
		d[i] = y * vol * 2.0 * pow(1.0 - t, 2.5)
	return _wav(d)
