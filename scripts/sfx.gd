extends Node
## Tiny synthesized sound effects (autoload "Sfx"), so the build needs no audio files.
## Replace with real sounds later: put .ogg files in res://audio/<name>.ogg and they win.

const RATE := 22050
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_streams = {
		"tap": _tone(880, 0.05, 0.25, "square", 0.0),
		"pick": _tone(660, 0.07, 0.3, "tri", 1.4),
		"place": _tone(300, 0.12, 0.4, "tri", -0.5),
		"fuse": _arp([523, 659, 784, 1046], 0.06, 0.35),
		"hit": _noise(0.07, 0.35, 1800),
		"hit_heavy": _noise(0.12, 0.5, 900),
		"pop": _tone(520, 0.12, 0.35, "sine", 1.8),
		"shot": _noise(0.09, 0.45, 3500),
		"goo": _tone(240, 0.14, 0.3, "sine", 1.0),
		"boom": _noise(0.25, 0.55, 500),
		"zap": _noise(0.18, 0.4, 5000),
		"whoosh": _noise(0.3, 0.3, 1200),
		"round_win": _arp([523, 659, 784], 0.09, 0.4),
		"round_lose": _arp([392, 330, 262], 0.11, 0.4),
		"win": _arp([523, 659, 784, 1046, 1318], 0.1, 0.45),
		"lose": _arp([392, 349, 294, 262], 0.14, 0.4),
		"coin": _arp([988, 1318], 0.06, 0.3),
		"tick": _tone(1200, 0.03, 0.2, "square", 0.0),
		"found": _arp([659, 988], 0.09, 0.4),
	}
	for k in _streams.keys():
		var path := "res://audio/%s.ogg" % k
		if ResourceLoader.exists(path):
			_streams[k] = load(path)

func play(name: String) -> void:
	if not Save.setting("sfx"):
		return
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
	p.pitch_scale = randf_range(0.94, 1.06)
	p.play()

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

func _arp(notes: Array, step: float, vol: float) -> AudioStreamWAV:
	var all := PackedFloat32Array()
	for f in notes:
		var w := _tone(f, step * 1.6, vol, "tri", 0.0)
		var bytes := w.data
		var start := int(all.size())
		var len := int(step * RATE)
		all.resize(start + len)
		for i in len:
			var j := i * 2
			all[start + i] = (bytes.decode_s16(j) / 32767.0) if j < bytes.size() else 0.0
	return _wav(all)
