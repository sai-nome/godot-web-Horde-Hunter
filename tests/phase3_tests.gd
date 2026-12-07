extends SceneTree
const Main = preload("res://scenes/main.tscn")
const Difficulty = preload("res://scripts/difficulty_manager.gd")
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
	await process_frame
	game.spawner.set_process(false)
	var d = game.difficulty
	var expected := [[10.0, 100, [100, 0, 0, 0, 0]], [11.0, 110, [75, 15, 0, 10, 0]], [12.0, 120, [60, 20, 10, 10, 0]], [13.0, 130, [50, 20, 10, 15, 5]], [14.0, 140, [40, 20, 10, 20, 10]]]
	for stage in range(5):
		d.reset()
		d.tick(stage * 60.0 + (16.0 if stage == 3 else 0.0))
		game.apply_difficulty()
		check(d.stage_index == stage and is_equal_approx(d.spawn_rate(), expected[stage][0]) and game.spawner.max_enemies == expected[stage][1], "stage %d settings" % (stage + 1))
		check(game.spawner.type_weights == expected[stage][2], "stage %d weights" % (stage + 1))
		check(is_equal_approx(game.spawner.spawn_interval, 5.0 / expected[stage][0]), "batch interval %d" % (stage + 1))
		game.spawner.rng.seed = 12345
		var counts := {"normal": 0, "fast": 0, "tank": 0, "exploder": 0, "charger": 0}
		for i in range(10000):
			counts[game.spawner.choose_type()] += 1
		for i in range(5):
			var key: String = ["normal", "fast", "tank", "exploder", "charger"][i]
			check(absf(counts[key] / 100.0 - expected[stage][2][i]) < 2.0, "stage %d %s distribution" % [stage + 1, key])
	d.reset()
	d.tick(179.99)
	check(not d.is_rush_active(), "rush has not started")
	d.tick(0.01)
	check(d.is_rush_active() and is_equal_approx(d.rush_remaining(), 15.0) and d.spawn_rate() == 26.0, "rush starts at 180")
	game.apply_difficulty()
	check(is_equal_approx(game.spawner.spawn_interval, 5.0 / 26.0) and game.spawner.max_enemies == 130, "rush doubles rate not cap")
	game.progress.pending_choices = 1
	game.show_next_upgrade()
	var frozen: float = d.elapsed
	await create_timer(0.1, true).timeout
	check(d.elapsed == frozen and d.rush_remaining() == 15.0, "rush clock pauses during upgrade")
	game.select_upgrade(game.current_choices[0])
	d.tick(15.0)
	check(not d.is_rush_active() and d.spawn_rate() == 13.0, "rush ends after 15 seconds")
	d.tick(110.0)
	check(d.stage_index == 4 and not game.game_over, "continues after five minutes")
	game.reset_game()
	await process_frame
	check(d.elapsed == 0 and d.stage_index == 0 and not d.is_rush_active() and game.spawner.max_enemies == 100, "retry resets difficulty")
	game.spawner.spawn_enemy(Vector2(10, 0), "tank")
	var tank = game.enemies.get_child(0)
	check(tank.hp == 200 and tank.speed == 95 and tank.experience_value == 2 and tank.base_score == 20, "tank stats")
	game.perform_attack()
	check(tank.hp == 100 and not tank.dead and game.total_kills == 0, "tank survives first hit")
	for i in range(10):
		game.spawner.spawn_enemy(Vector2(10, 0))
	game.attack.cooldown_remaining = 0.0
	game.perform_attack()
	check(game.total_kills == 11 and game.score.last_kills == 11 and game.score.last_multiplier == 1.5 and game.score.total_score == 180, "mixed score with kill multiplier")
	check(game.progress.level == 2 and is_equal_approx(game.progress.experience, 2.6), "enemy-specific experience and 10 kill bonus")
	game.reset_game()
	await process_frame
	game.spawner.spawn_enemy(Vector2(200, 0), "fast")
	var fast = game.enemies.get_child(0)
	check(fast.hp == 35 and fast.speed == 165 and fast.contact_damage == 10 and fast.experience_value == 1 and fast.base_score == 10, "fast enemy stats")
	game.reset_game()
	await process_frame
	d.tick(240.0)
	game.apply_difficulty()
	var start := Time.get_ticks_usec()
	game.spawner._process(50.0)
	var spawn_ms := (Time.get_ticks_usec() - start) / 1000.0
	check(game.spawner.living_count() == 140 and game.spawner.elapsed == 0.0, "140 cap and no spawn backlog")
	start = Time.get_ticks_usec()
	for enemy in game.enemies.get_children():
		enemy._physics_process(1.0 / 60.0)
	var move_ms := (Time.get_ticks_usec() - start) / 1000.0
	print("Headless: spawn 140 = %.3f ms; update 140 enemy movements = %.3f ms" % [spawn_ms, move_ms])
	game.spawner._process(30.0)
	check(game.spawner.living_count() == 140 and game.spawner.elapsed == 0.0, "no backlog at cap")
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: stages, distributions, rush, score, enemies, cap and retry")
	quit(1 if failures else 0)
