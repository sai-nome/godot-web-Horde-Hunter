extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = preload("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var start: Button
	for child in game.hud.dialog.get_children():
		if child is Button and child.text == game.hud.tr("start"):
			start = child
	check(start != null, "title start button")
	start.pressed.emit()
	check(game.state == "CHARACTER_SELECT" and paused, "start opens paused character selection")
	game.hud.character_selected.emit(0)
	game.hud.map_selection_requested.emit()
	check(game.state == "MAP_SELECT", "character selection opens map selection")
	var cards: HBoxContainer = game.hud.dialog.get_node("MapCards")
	var info: Label = game.hud.dialog.get_node("MapDescription")
	for i in 3:
		cards.get_child(i).mouse_entered.emit()
		check(info.text == game.hud.tr(["map_grassland_desc", "map_desert_desc", "map_snow_desc"][i]), "hover description %d" % i)
	game.toggle_pause()
	check(game.state == "MAP_SELECT" and paused, "pause key cannot leave map selection")
	cards.get_child(2).pressed.emit()
	check(game.state == "COUNTDOWN" and game.selected_map == 2 and game.progress.map_index == 2, "map card starts chosen stage")
	game._on_countdown_finished()
	game.spawner.set_process(false)
	game.toggle_pause()
	check(game.state == "PAUSED" and paused, "pause menu")
	var retry_button: Button
	var title_button: Button
	for child in game.hud.dialog.get_children():
		if child is Button:
			if child.text == game.hud.tr("retry"):
				retry_button = child
			if child.text == game.hud.tr("title"):
				title_button = child
	check(retry_button != null and title_button != null, "pause includes retry and title")
	game.player.hp = 50
	retry_button.pressed.emit()
	check(game.state == "COUNTDOWN" and game.player.hp == 100 and game.selected_map == 2, "pause retry resets run and retains map")
	game._on_countdown_finished()
	game.toggle_pause()
	for child in game.hud.dialog.get_children():
		if child is Button and child.text == game.hud.tr("title"):
			title_button = child
	title_button.pressed.emit()
	check(game.state == "TITLE" and paused, "pause title returns to start")
	game.reset_game()
	await process_frame
	game.spawner.set_process(false)
	game.spawner.spawn_enemy(Vector2(150, 0), "frost_stalker")
	var frost = game.enemies.get_child(0)
	check(frost.hp == 50 and frost.speed == 110.0, "snow enemy has standard HP")
	frost._physics_process(0.1)
	var direction: Vector2 = frost.dash_direction
	check(frost.charger_state == frost.ChargerState.WINDUP, "snow enemy telegraphs dash")
	game.player.position = Vector2(0, 80)
	frost._physics_process(0.5)
	check(frost.charger_state == frost.ChargerState.DASH and frost.dash_direction == direction and frost.current_contact_damage() == 10, "snow dash direction and damage")
	frost.register_player_hit()
	check(not frost.can_hit_player(), "snow dash cannot hit twice")
	game.reset_game()
	await process_frame
	game.spawner.set_process(false)
	game.progress.ranks.speed = 5
	game.progress.ranks.radius = 4
	game.progress.pending_choices = 1
	game.selecting_upgrade = true
	game.current_choices = ["radius"]
	game.select_upgrade("radius")
	check(game.progress.convergence_unlocked, "two capped skills unlock unique skill")
	check(game.hud.combo_banner.visible and game.hud.combo_label.text.contains(game.tr("convergence")), "combo unlock displays skill announcement")
	game.spawner.spawn_enemy(Vector2(145, 0), "normal")
	game.perform_attack()
	check(game.total_kills == 1, "unique pull brings enemy into attack")
	game.reset_game()
	check(not game.progress.convergence_unlocked and game.progress.map_index == 2, "retry resets unique skill and retains map")
	check(not game.hud.combo_banner.visible, "retry clears combo announcement")
	var p = game.progress
	p.level = 5
	for map in 3:
		p.map_index = map
		var seen := false
		for i in 100:
			var choices: Array = p.candidates(100, 100)
			var expected: String = ["grass_stride", "desert_wave", "snow_vigor"][map]
			seen = seen or expected in choices
			for other in ["grass_stride", "desert_wave", "snow_vigor"]:
				if other != expected:
					check(other not in choices, "other maps' skill excluded")
		check(seen, "map-specific skill available %d" % map)
	for pair in [[0, "grass_stride"], [1, "desert_wave"], [2, "snow_vigor"]]:
		game.selected_map = pair[0]
		game.reset_game()
		game.selecting_upgrade = true
		game.progress.pending_choices = 1
		game.current_choices = [pair[1]]
		game.select_upgrade(pair[1])
		match pair[1]:
			"grass_stride": check(is_equal_approx(game.player.speed, 194.4), "grass skill changes speed")
			"desert_wave": check(is_equal_approx(game.player.attack_radius, 88.0), "desert skill changes radius")
			"snow_vigor": check(game.player.max_hp == 120 and game.player.hp == 120, "snow skill changes HP")
	game.queue_free()
	paused = false
	await process_frame
	if failures == 0:
		print("PASS: map cards, pause actions, snow dash, unique and map skills")
	quit(1 if failures else 0)
