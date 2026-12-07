extends SceneTree
const Characters = preload("res://scripts/characters.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = preload("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.achievements.path = ProjectSettings.globalize_path("res://build/character_test_%d.cfg" % Time.get_ticks_usec())
	game.achievements.unlocked.clear()
	game.hud.character_selection_requested.emit()
	var cards: GridContainer = game.hud.dialog.get_node("CharacterCards")
	check(game.state == "CHARACTER_SELECT" and paused, "start opens character selection paused")
	check(not cards.get_node("CharacterCard0").disabled and cards.get_node("CharacterCard1").disabled and cards.get_node("RandomCard").disabled, "locked roster and random disabled")
	game.select_character(1)
	game.select_character(-1)
	check(game.state == "CHARACTER_SELECT" and game.selected_character == 0, "locked and unavailable random cannot be selected")
	game.achievements.unlocked.survive = true
	check(game.achievements.save_data(), "save unlock achievement")
	var loaded = preload("res://scripts/achievement_manager.gd").new()
	loaded.path = game.achievements.path
	loaded.load_data()
	check(1 in Characters.unlocked_indices(loaded.unlocked), "saved achievement unlocks character after reload")
	game.hud.show_character_selection(game.achievements.unlocked)
	cards = game.hud.dialog.get_node("CharacterCards")
	check(not cards.get_node("CharacterCard1").disabled and not cards.get_node("RandomCard").disabled, "achievement unlocks character and random")
	game.select_character(1)
	check(game.state == "CHARACTER_SELECT" and game.player.character_index == 1 and game.player.attack_radius == 110.0 and game.player.speed == 185.0, "selection sets character and stats")
	game.hud.dialog.get_node("StageButton").pressed.emit()
	check(game.state == "MAP_SELECT", "stage button confirms selection")
	game.select_map(0)
	check(game.player.attack_radius == 110.0, "start preserves selected radius")
	game._on_countdown_finished()
	game.spawner.set_process(false)
	game.spawner.spawn_enemy(game.player.global_position + Vector2(145, 0), "normal")
	var target = game.enemies.get_child(0)
	game.perform_attack()
	check(not target.dead, "outside selected character radius remains alive")
	target.queue_free()
	await process_frame

	game.reset_game()
	check(game.selected_character == 1 and game.player.attack_radius == 110.0, "retry preserves character radius")
	game.progress.ranks.radius = 0
	game.selecting_upgrade = true
	game.current_choices = ["radius"]
	game.progress.pending_choices = 1
	game.select_upgrade("radius")
	check(is_equal_approx(game.player.attack_radius, 121.0), "radius upgrade uses character base")
	game.return_to_title()
	for i in 20:
		game.show_character_selection()
		game.select_character(-1)
		check(game.random_character_selected and game.state == "CHARACTER_SELECT" and game.hud.dialog.get_node("SelectedCharacter").text.contains(game.tr("character_random")), "random hides identity")
		game.show_map_selection()
		game.select_map(0)
		check(game.selected_character in [0, 1], "random uses unlocked roster")
		game.return_to_title()
	game.achievements.unlocked = {"survive": true, "kills100": true, "combo": true, "all_stages": true}
	for i in Characters.ROSTER.size():
		game.show_character_selection()
		game.select_character(i)
		check(game.player.attack_radius == Characters.ROSTER[i].radius, "each character radius %d" % i)
		game.return_to_title()
	var achievement_path: String = game.achievements.path
	game.queue_free()
	paused = false
	await process_frame
	if FileAccess.file_exists(achievement_path):
		DirAccess.remove_absolute(achievement_path)
	if failures == 0:
		print("PASS: character selection, unlocks, random, radius upgrades and retry")
	quit(1 if failures else 0)
