extends SceneTree
const Score = preload("res://scripts/score_manager.gd")
const Main = preload("res://scenes/main.tscn")
var failures := 0
func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", description)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	for pair in [[0, 0], [5, 50], [9, 90], [10, 150], [20, 400], [30, 750], [40, 1200], [50, 1750], [60, 2100]]:
		check(Score.points_for(pair[0]) == pair[1], "score for %d" % pair[0])
	var game = Main.instantiate()
	game.skip_title_for_tests = true
	root.add_child(game)
	await process_frame
	game.spawner.set_process(false)
	game.spawner._process(0.49)
	check(game.spawner.living_count() == 0, "no spawn before interval")
	game.spawner._process(0.01)
	check(game.spawner.living_count() == 5, "five enemies per interval")
	var first_batch = game.enemies.get_children()
	for i in range(first_batch.size()):
		var distance: float = first_batch[i].global_position.distance_to(game.player.global_position)
		check(distance >= 199.99 and distance <= 350.01, "spawn distance")
		for j in range(i):
			check(first_batch[i].global_position.distance_to(first_batch[j].global_position) >= 16.0, "batch positions do not overlap")
	var start_usec := Time.get_ticks_usec()
	game.spawner._process(9.0)
	var spawn_usec := Time.get_ticks_usec() - start_usec
	print("Headless spawn time for 90 enemies: %.3f ms" % (spawn_usec / 1000.0))
	check(game.spawner.living_count() == 95, "19 batches spawn 95 enemies")
	game.spawner.max_enemies = 98
	game.spawner._process(0.5)
	check(game.spawner.living_count() == 98, "partial batch respects cap")
	game.spawner.elapsed = 1.0
	game.spawner._process(1.0)
	check(game.spawner.living_count() == 98, "spawn cap")
	var all = game.enemies.get_children()
	for i in range(all.size()):
		all[i].global_position = Vector2(10, 0) if i < 20 else Vector2(150, 0)
	game.perform_attack()
	check(game.score.last_kills == 20 and game.score.total_score == 400, "area attack and score")
	check(game.spawner.living_count() == 78, "only enemies in radius are removed")
	game.spawner.max_enemies = 100
	game.spawner._process(0.5)
	check(game.spawner.living_count() == 83, "spawning resumes after kills")
	check(game.attack.cooldown_remaining == 8.0, "cooldown begins")
	check(game.attack.attack(Vector2.ZERO, 1000.0, game.enemies).is_empty(), "cooldown blocks attack")
	game.attack.tick(8.0)
	check(game.attack.cooldown_remaining == 0.0, "cooldown expires")
	var empty: Array = game.attack.attack(Vector2(10000, 10000), 80.0, game.enemies)
	check(empty.is_empty() and game.attack.cooldown_remaining == 8.0, "empty attack still starts cooldown")
	var dead_enemy = all[0]
	check(not dead_enemy.take_damage(100), "enemy cannot be counted twice")
	game.reset_game()
	check(game.score.total_score == 0 and game.score.max_kills == 0 and game.attack.cooldown_remaining == 0.0 and game.player.position == Vector2.ZERO, "reset state")
	await process_frame
	check(game.spawner.living_count() == 0, "reset removes enemies")
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: score, spawn cap, area attack, cooldown and reset")
	quit(1 if failures else 0)
