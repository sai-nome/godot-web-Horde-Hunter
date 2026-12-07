extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var sound = preload("res://scripts/sound_manager.gd").new()
	root.add_child(sound)
	sound.play_music("title")
	var title: AudioStreamPlayer = sound.music_players[sound.music_index]
	var menu_ok: bool = title.stream is AudioStreamOggVorbis and title.stream.loop and title.playing
	sound.play_music("selection")
	var selection: AudioStreamPlayer = sound.music_players[sound.music_index]
	menu_ok = menu_ok and selection.stream is AudioStreamOggVorbis and selection.stream.loop and selection.playing and sound.sounds.has("menu_select")
	sound.play_music("battle")
	var player: AudioStreamPlayer = sound.music_players[sound.music_index]
	var ok: bool = menu_ok and player.stream is AudioStreamOggVorbis and player.stream.loop and player.playing
	var original_index: int = sound.music_index
	sound.play_music("final")
	if not ResourceLoader.exists("res://assets/audio/bgm/final.ogg"):
		ok = ok and sound.music_index == original_index and player.playing
	sound.queue_free()
	await process_frame
	if ok:
		print("PASS: title, selection and battle music loop; menu sound loads; final rush continues battle music")
	else:
		printerr("FAIL: battle music or final rush fallback")
	quit(0 if ok else 1)
