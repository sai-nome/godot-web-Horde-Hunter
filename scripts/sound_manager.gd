extends Node
const CUES := ["attack", "kill", "explosion", "chain", "mass30", "mass50", "mass100", "mass150", "hit", "level", "select", "combo_unlock", "menu_select", "horde", "final", "timeout", "gameover"]
var sounds := {}
var voices: Array[AudioStreamPlayer] = []
var cursor := 0
var last_chain_ms := -10000
var music_players: Array[AudioStreamPlayer] = []
var music_index := 0
var current_music := ""
var music_tween: Tween
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus_name in ["SFX", "BGM"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
	for kind in CUES:
		var path := "res://assets/audio/sfx/%s.wav" % kind
		if ResourceLoader.exists(path):
			sounds[kind] = load(path)
	var blast_path := "res://assets/audio/sfx/reference_explosion.wav"
	if ResourceLoader.exists(blast_path):
		var blast: AudioStream = load(blast_path)
		for kind in ["kill", "mass30", "mass50", "mass100", "mass150"]:
			sounds[kind] = blast
	for i in range(4):
		var voice := AudioStreamPlayer.new()
		voice.bus = "SFX"
		voice.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(voice)
		voices.append(voice)
	for i in range(2):
		var music := AudioStreamPlayer.new()
		music.bus = "BGM"
		music.process_mode = Node.PROCESS_MODE_ALWAYS
		music.volume_db = -80.0
		add_child(music)
		music_players.append(music)
func play_sound(kind: String) -> void:
	if kind == "mass":
		kind = "mass30"
	if kind == "chain":
		var now := Time.get_ticks_msec()
		if now - last_chain_ms < 100:
			return
		last_chain_ms = now
	if DisplayServer.get_name() == "headless" or not sounds.has(kind) or voices.is_empty():
		return
	var voice := voices[cursor % voices.size()]
	cursor += 1
	voice.stop()
	voice.stream = sounds[kind]
	voice.pitch_scale = 1.12 if kind == "kill" else (0.78 if kind == "mass150" else (0.85 if kind == "mass100" else (0.93 if kind == "mass50" else 1.0)))
	voice.volume_db = -10.0 if kind == "kill" else (-4.0 if kind in ["mass30", "mass50", "mass100", "mass150"] else 0.0)
	voice.play()
func play_music(kind: String) -> void:
	if kind == current_music and music_players[music_index].playing:
		return
	var path := "res://assets/audio/bgm/%s.ogg" % kind
	# Keep the battle loop playing during FINAL RUSH until a separate track is supplied.
	if kind == "final" and not ResourceLoader.exists(path) and music_players[music_index].playing:
		return
	var next := 1 - music_index
	var previous := music_players[music_index]
	var current := music_players[next]
	if music_tween and music_tween.is_valid():
		music_tween.kill()
	current.stop()
	current.stream = load(path) if ResourceLoader.exists(path) else null
	if current.stream is AudioStreamOggVorbis:
		current.stream = current.stream.duplicate()
		current.stream.loop = true
	current.volume_db = -80.0
	if current.stream:
		current.play()
	music_tween = create_tween().set_parallel(true)
	music_tween.tween_property(previous, "volume_db", -80.0, 0.5)
	if current.stream:
		music_tween.tween_property(current, "volume_db", 0.0, 0.5)
	music_index = next
	current_music = kind if current.stream else ""
func _exit_tree() -> void:
	for voice in voices + music_players:
		voice.stop()
		voice.stream = null
	voices.clear()
	music_players.clear()
	sounds.clear()
