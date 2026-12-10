extends Node
## Dev test: `godot -- audiotest` checks every sound file loads, the music
## loops, crossfades between tracks, ducks under jingles and obeys the switch.
func _ready() -> void:
	if not "audiotest" in OS.get_cmdline_user_args():
		queue_free(); return
	_run.call_deferred()

func _vols() -> String:
	var out := []
	for m in Sfx._music:
		out.append("%s%.1f" % ["*" if m.playing else "-", m.volume_db])
	return " ".join(out)

func _run() -> void:
	var fails := []
	for k in Sfx.SOUNDS:
		var s = Sfx._streams.get(k)
		if not (s is AudioStreamOggVorbis): fails.append("sfx " + k)
		elif s.get_length() <= 0.0: fails.append("empty " + k)
	for t in ["menu", "battle"]:
		var s = Sfx._tracks.get(t)
		if not (s is AudioStreamOggVorbis) or not s.loop: fails.append("music " + t)
		else: print("AUDIOTEST track %s %.1fs loop=%s" % [t, s.get_length(), s.loop])
	await get_tree().create_timer(2.0).timeout
	print("AUDIOTEST home track=%s %s" % [Sfx._track, _vols()])
	if Sfx._track != "menu": fails.append("menu not playing on home")
	Sfx.music("battle")
	await get_tree().create_timer(1.5).timeout
	print("AUDIOTEST battle track=%s %s" % [Sfx._track, _vols()])
	var cur: AudioStreamPlayer = Sfx._music[Sfx._cur]
	var other: AudioStreamPlayer = Sfx._music[1 - Sfx._cur]
	if not cur.playing or cur.volume_db < Sfx.MUSIC_DB - 1.0: fails.append("battle not up: %.1f" % cur.volume_db)
	if other.playing: fails.append("menu still playing")
	Sfx.play("round_win")
	await get_tree().create_timer(0.6).timeout
	print("AUDIOTEST ducked %s" % _vols())
	if cur.volume_db > Sfx.MUSIC_DB - 6.0: fails.append("no duck: %.1f" % cur.volume_db)
	await get_tree().create_timer(3.0).timeout
	print("AUDIOTEST restored %s" % _vols())
	if cur.volume_db < Sfx.MUSIC_DB - 1.0: fails.append("duck stuck: %.1f" % cur.volume_db)
	Save.set_setting("music", false)
	Sfx.music("menu")
	await get_tree().create_timer(1.5).timeout
	print("AUDIOTEST off %s" % _vols())
	for m in Sfx._music:
		if m.playing: fails.append("music on while switched off")
	Save.set_setting("music", true)
	Sfx.music("menu")
	await get_tree().create_timer(1.5).timeout
	print("AUDIOTEST on again track=%s %s" % [Sfx._track, _vols()])
	if not Sfx._music[Sfx._cur].playing: fails.append("music did not come back")
	print("AUDIOTEST fails=%s" % str(fails))
	get_tree().quit()
