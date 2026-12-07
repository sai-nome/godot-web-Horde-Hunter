extends SceneTree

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
	for index in range(3):
		game.show_character_selection()
		game.select_character(0)
		game.show_map_selection()
		var cards: HBoxContainer = game.hud.dialog.get_node("MapCards")
		check(cards.get_child_count() == 3, "three maps are selectable")
		cards.get_child(index).pressed.emit()
		check(game.selected_map == index and game.arena.map_index == index and game.spawner.map_index == index, "map selection %d" % index)
		check(game.arena.blocked[game.arena.cell_index(Vector2.ZERO)] == 0, "center is open %d" % index)
		var unreachable := 0
		for i in game.arena.blocked.size():
			if game.arena.blocked[i] == 0 and game.arena.distances[i] < 0:
				unreachable += 1
		check(unreachable == 0, "map %d walkable cells are connected" % index)
		for rect in game.arena.obstacles:
			check(not game.arena.is_spawn_valid(rect.get_center(), Vector2.ZERO), "no spawn inside obstacle on map %d" % index)
		game.spawner.type_weights = [100, 0, 0, 0, 0]
		var expected: String = ["normal", "sand_runner", "frost_stalker"][index]
		check(game.spawner.choose_type() == expected, "exclusive enemy %d" % index)
		game.spawner.spawn_enemy(Vector2(200, 0), expected)
		var foe = game.enemies.get_child(0)
		var before: float = foe.global_position.distance_to(game.player.global_position)
		foe._physics_process(0.1)
		check(foe.global_position.distance_to(game.player.global_position) < before, "map %d exclusive enemy pursues player" % index)
		foe.queue_free()
		await process_frame
		game.return_to_title()
	game.start_run()
	check(game.selected_map == 2 and game.spawner.map_index == 2, "selected map persists through start")
	game.reset_game()
	check(game.selected_map == 2 and game.arena.map_index == 2, "retry preserves selected map")
	game.progress.ranks.speed = 1
	game.progress.ranks.radius = 5
	game.update_hud()
	check(game.hud.upgrades_container.get_node("Skill_speed").get_theme_color("font_color") == Color("f16d73") and game.hud.upgrades_container.get_node("Skill_radius").get_theme_color("font_color") == Color("ce8cff"), "acquired skill colors use current ranks")
	for sample in [[9, 9.0], [10, 10.5], [30, 33.0]]:
		game.reset_game()
		await process_frame
		game.spawner.set_process(false)
		for i in sample[0]:
			game.spawner.spawn_enemy(Vector2(10, 0), "normal")
		game.perform_attack()
		var actual: float = game.progress.experience
		for level in range(1, game.progress.level):
			actual += 10.0 + 5.0 * (level - 1)
		check(is_equal_approx(actual, sample[1]), "experience bonus at %d kills" % sample[0])
	game.reset_game()
	await process_frame
	game.spawner.set_process(false)
	game.progress.ranks.experience = 1
	for i in range(10):
		game.spawner.spawn_enemy(Vector2(10, 0), "normal")
	game.perform_attack()
	check(game.progress.level == 2 and is_equal_approx(game.progress.experience, 1.55), "XP skill and group bonus multiply without losing fractions")
	game.queue_free()
	paused = false
	await process_frame
	if failures == 0:
		print("PASS: map selection, connectivity, exclusive enemies, skill colors and XP bonuses")
	quit(1 if failures else 0)
