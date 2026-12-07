extends SceneTree
const Main = preload("res://scenes/main.tscn")
const Settings = preload("res://scripts/game_settings.gd")
const I18n = preload("res://scripts/i18n.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = Main.instantiate()
	game.skip_title_for_tests = true
	root.add_child(game)
	await physics_frame
	game.spawner.set_process(false)
	game.set_process(false)
	var obstacles: Array = game.arena.OBSTACLES
	for i in range(obstacles.size()):
		for j in range(i):
			var a: Rect2 = obstacles[i]
			var b: Rect2 = obstacles[j]
			var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
			var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
			check(Vector2(dx, dy).length() >= 120.0, "obstacle clearance %d %d" % [i, j])
	for i in range(game.arena.blocked.size()):
		if game.arena.blocked[i] == 0:
			check(game.arena.distances[i] >= 0, "walkable grid connected")
	game.spawner.spawn_enemy(Vector2(200, 0), "normal")
	var enemy = game.enemies.get_child(0)
	enemy.speed = 0
	enemy.chase(2.1)
	check(enemy.stuck_active and enemy.hp == 50, "stationary chaser detected without deletion")
	enemy.global_position += Vector2(20, 0)
	enemy.chase(2.1)
	check(not enemy.stuck_active, "stuck recovery recorded")
	game.spawner.spawn_enemy(Vector2(160, 0), "charger")
	var charger = game.enemies.get_child(1)
	charger.charger_state = charger.ChargerState.WINDUP
	charger.state_remaining = 0.6
	charger.update_charger(0.5)
	check(not charger.stuck_active, "windup is not stuck")
	game.reset_game()
	await physics_frame
	game.player.global_position = Vector2(760, -200)
	game.player.invulnerability_remaining = 999.0
	game.arena.rebuild_field(game.arena.nearest_open_index(game.player.global_position))
	var types := ["normal", "fast", "tank", "exploder", "charger"]
	for i in range(types.size()):
		game.spawner.spawn_enemy(Vector2(270, -230 + i * 15), types[i])
	Engine.time_scale = 5.0
	for i in range(260):
		await physics_frame
	Engine.time_scale = 1.0
	for foe in game.enemies.get_children():
		check(foe.global_position.x > 730.0, "enemy type %s navigates around wall" % foe.enemy_type)
	game.reset_game()
	await physics_frame
	for language in ["en", "ja"]:
		game.settings.language = language
		game.settings.apply()
		for id in game.progress.OPTIONS + game.progress.SPECIAL.keys():
			check(TranslationServer.translate(id) != id and TranslationServer.translate(id + "_desc") != id + "_desc", "translation for %s %s" % [language, id])
	game.settings.language = "ja"
	game.settings.apply()
	check(TranslationServer.translate("speed") == "疾走" and TranslationServer.translate("chain_master") == "爆発連鎖", "Japanese skill names")
	var font: Font = load("res://assets/fonts/MPLUSRounded1c-Bold.ttf")
	for key in I18n.TEXT:
		for char in I18n.TEXT[key][1]:
			if char.unicode_at(0) != 10:
				check(font.has_char(char.unicode_at(0)), "font glyph for " + char)
	game.progress.ranks.radius = 2
	game.hud.show_choices(["radius"], game.progress)
	var skill: Button = game.hud.dialog.get_node("SkillCards").get_child(0)
	var card_content: VBoxContainer = skill.get_child(0).get_child(0)
	check(card_content.get_child(1).text.contains("衝撃波拡大") and card_content.get_child(4).text.contains("96 → 104"), "skill values reflect stats")
	game.hud.hide_overlay()
	game.toggle_pause()
	check(paused and game.hud.menu_state == "pause", "pause menu stops game")
	var elapsed: float = game.difficulty.elapsed
	await create_timer(0.1, true).timeout
	check(game.difficulty.elapsed == elapsed, "pause stops timer")
	game.hud.show_settings()
	check(game.hud.menu_state == "settings", "settings available from pause")
	game.toggle_pause()
	check(not paused, "resume")
	game.settings.master = 0.4
	game.settings.sfx = 0.3
	game.settings.apply()
	check(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.4) and is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("SFX")), 0.3), "audio volume bus settings")
	check(game.sound.voices.size() == 4 and game.sound.sounds.size() == game.sound.CUES.size(), "bounded sound voices and cues")
	var settings_path := "res://tests/settings_test_%d.cfg" % Time.get_ticks_usec()
	game.settings.path = settings_path
	game.settings.shake = false
	game.settings.quality = 2
	game.settings.save_settings()
	var restored = Settings.new()
	restored.path = settings_path
	restored.load_settings()
	check(restored.language == "ja" and is_equal_approx(restored.master, 0.4) and is_equal_approx(restored.sfx, 0.3) and not restored.shake and restored.quality == 2, "settings saved and restored")
	restored.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))
	game.start_shake(100)
	check(game.shake_remaining == 0.0, "shake disabled")
	game.settings.shake = true
	var player_position: Vector2 = game.player.position
	game.start_shake(100)
	game.start_shake(100)
	check(game.shake_amplitude <= 10 and is_equal_approx(game.shake_remaining, 0.25), "shake capped")
	game.update_shake(1.0)
	check(game.player.position == player_position and game.player.get_node("Camera2D").offset == Vector2.ZERO, "shake only moves camera and clears")
	for pair in [[1, "kill"], [9, "kill"], [10, "multi"], [30, "mega"], [50, "massacre"], [100, "crusher"]]:
		check(game.kill_category(pair[0]) == pair[1], "kill category %d" % pair[0])
	game.reset_game()
	await physics_frame
	game.settings.quality = 0
	for i in range(180):
		game.spawner.spawn_enemy(Vector2(10, 0), "normal")
	var start := Time.get_ticks_usec()
	game.perform_attack()
	var low_time := (Time.get_ticks_usec() - start) / 1000.0
	var low_effects: int = game.effects.get_child_count()
	var low_score: int = game.score.total_score
	game.reset_game()
	await physics_frame
	game.settings.quality = 2
	for i in range(180):
		game.spawner.spawn_enemy(Vector2(10, 0), "normal")
	start = Time.get_ticks_usec()
	game.perform_attack()
	var high_time := (Time.get_ticks_usec() - start) / 1000.0
	var high_effects: int = game.effects.get_child_count()
	check(game.score.total_score == low_score and game.total_kills == 180 and low_effects < high_effects, "quality changes effects but not scoring")
	print("Headless: 180 kills low %.3f ms / %d effects, high %.3f ms / %d effects; static memory %.2f MiB" % [low_time, low_effects, high_time, high_effects, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: map clearance, connectivity, stuck detection, i18n, UI, pause, settings, sound and shake")
	quit(1 if failures else 0)
