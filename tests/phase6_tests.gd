extends SceneTree
const Main = preload("res://scenes/main.tscn")
const Progression = preload("res://scripts/progression.gd")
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
	game.player.invulnerability_remaining = 999.0
	check(game.arena.WIDTH * game.arena.CELL == 2560 and game.arena.HEIGHT * game.arena.CELL == 1920, "map 80 percent")
	game.difficulty.tick(269.99)
	check(not game.difficulty.is_final_rush(), "final rush not early")
	game.difficulty.tick(0.01)
	game.apply_difficulty()
	check(game.difficulty.is_final_rush() and game.difficulty.spawn_rate() == 42 and game.spawner.max_enemies == 180, "final rush rate and cap")
	game.reset_game()
	var p = Progression.new()
	p.level = 4
	for i in range(30):
		for id in p.candidates(100, 100):
			check(id not in p.SPECIAL, "special locked before level five")
	p.level = 5
	for i in range(30):
		var choices: Array = p.candidates(100, 100)
		var special_count := 0
		for id in choices:
			if id in p.SPECIAL:
				special_count += 1
		check(choices.size() == 3 and special_count == 1, "one special and two normal candidates")
	for id in p.SPECIAL:
		p.special_ranks[id] = p.SPECIAL[id].max
	for id in p.candidates(100, 100):
		check(id not in p.SPECIAL, "maxed special excluded")
	for i in range(4):
		game.selecting_upgrade = true
		game.progress.pending_choices = 1
		game.current_choices = ["chain_master"]
		game.select_upgrade("chain_master")
	check(game.progress.special_ranks.chain_master == 3, "special selection respects maximum")
	game.reset_game()
	game.spawner.spawn_enemy(Vector2(20, 0), "normal")
	game.spawner.spawn_enemy(Vector2(-1000, 0), "normal")
	await physics_frame
	var far_enemy = game.enemies.get_child(1)
	var initial_distance: float = far_enemy.global_position.distance_to(game.player.global_position)
	for i in range(20):
		await physics_frame
	check(is_instance_valid(far_enemy) and far_enemy.global_position.distance_to(game.player.global_position) < initial_distance, "offscreen enemy survives and approaches")
	game.perform_attack()
	check(game.total_kills == 1 and game.spawner.living_count() == 1, "spawn accounting after kill")
	far_enemy.queue_free()
	await process_frame
	await process_frame
	check(game.spawner.living_count() == 0, "other removal accounting")
	game.reset_game()
	await physics_frame
	game.progress.special_ranks.chain_master = 1
	game.spawner.spawn_enemy(Vector2(0, 0), "exploder")
	game.spawner.spawn_enemy(Vector2(110, 0), "normal")
	game.perform_attack()
	check(game.total_kills == 2 and game.score.total_score == 20, "chain master increases radius")
	game.reset_game()
	await physics_frame
	check(not game.progress.SPECIAL.has("blast_power"), "blast power upgrade removed")
	game.spawner.spawn_enemy(Vector2(0, 0), "exploder")
	game.spawner.spawn_enemy(Vector2(90, 0), "tank")
	var tank = game.enemies.get_child(1)
	game.perform_attack()
	check(tank.hp == 100 and game.player.hp == 100, "base explosion damage and player safety")
	game.reset_game()
	await physics_frame
	game.progress.special_ranks.magnet = 3
	game.player.attack_radius = 200
	game.player.global_position = Vector2(350, -70)
	game.spawner.spawn_enemy(Vector2(350, -310), "normal")
	var pulled = game.enemies.get_child(0)
	game.perform_attack()
	check(not pulled.dead and pulled.global_position.y <= -290.0, "magnet cannot pull through wall")
	game.reset_game()
	await physics_frame
	game.progress.special_ranks.double = 1
	game.spawner.spawn_enemy(Vector2(20, 0), "normal")
	game.perform_attack()
	check(game.score.total_score == 0 and game.progress.experience == 0 and game.active_attack.direct == 1, "double waits to finalize first wave")
	game.progress.pending_choices = 1
	game.show_next_upgrade()
	var pending: float = game.active_attack.pending
	await create_timer(0.1, true).timeout
	check(game.active_attack.pending == pending, "double timer stops while paused")
	game.select_upgrade(game.current_choices[0])
	game.spawner.spawn_enemy(Vector2(30, 0), "normal")
	game._process(0.31)
	check(game.score.total_score == 20 and is_equal_approx(game.progress.experience, 2.0 * (1.0 + 0.1 * game.progress.ranks.experience)) and game.active_attack.is_empty(), "two waves score and award once")
	game.reset_game()
	await physics_frame
	game.progress.special_ranks.double = 1
	game.spawner.spawn_enemy(Vector2(20, 0), "tank")
	game.spawner.spawn_enemy(Vector2(110, 0), "exploder")
	game.perform_attack()
	var second_tank = game.enemies.get_child(0)
	check(second_tank.hp == 100, "first wave damages tank once")
	game.player.global_position = Vector2(50, 0)
	game._process(0.31)
	check(second_tank.dead and game.total_kills == 2 and game.score.total_score == 30 and game.progress.experience == 3.0, "second wave uses new center and explosion chains")
	game.reset_game()
	await physics_frame
	game.progress.special_ranks.double = 1
	game.spawner.spawn_enemy(Vector2(20, 0), "tank")
	game.perform_attack()
	var surviving_tank = game.enemies.get_child(0)
	game._process(0.31)
	check(surviving_tank.hp == 50 and game.score.total_score == 0, "second wave deals 50 percent damage")
	game.reset_game()
	await physics_frame
	game.player.hp = 50
	game.progress.special_ranks.blood = 2
	game.progress.special_ranks.momentum = 2
	for i in range(30):
		game.spawner.spawn_enemy(Vector2(10, 0), "normal")
	game.perform_attack()
	check(game.player.hp == 60 and is_equal_approx(game.attack.cooldown_remaining, 7.0), "blood and momentum once at thresholds")
	check(game.score.total_score == 750 and game.spawner.living_count() == 0, "score and accounting")
	game.reset_game()
	await physics_frame
	game.progress.special_ranks.double = 1
	game.progress.special_ranks.blood = 3
	game.player.hp = 1
	for i in range(20):
		game.spawner.spawn_enemy(Vector2(10, 0), "normal")
	game.perform_attack()
	game.player.invulnerability_remaining = 0
	game.player.take_damage(10)
	check(game.game_over and game.player.hp == 0 and game.score.total_score == 400 and game.active_attack.is_empty(), "death finalizes without revival")
	game.reset_game()
	check(not paused and game.progress.special_ranks.double == 0 and not game.difficulty.is_final_rush(), "retry resets specials and rush")
	await physics_frame
	game.progress.special_ranks.double = 1
	game.spawner.spawn_enemy(Vector2(10, 0), "normal")
	game.perform_attack()
	game.difficulty.tick(299.99)
	game._process(0.02)
	check(game.game_over and game.score.total_score == 10 and game.progress.experience == 1.0 and game.active_attack.is_empty(), "timeout cancels extra wave and finalizes")
	game.reset_game()
	await physics_frame
	game.spawner.max_enemies = 180
	var start := Time.get_ticks_usec()
	game.spawner._process(30.0)
	print("Headless: spawn 180 = %.3f ms" % ((Time.get_ticks_usec() - start) / 1000.0))
	check(game.spawner.living_count() == 180, "final rush cap")
	game.spawner._process(30.0)
	check(game.spawner.living_count() == 180 and game.spawner.elapsed == 0.0, "no over-cap spawn or backlog")
	start = Time.get_ticks_usec()
	for enemy in game.enemies.get_children():
		enemy._physics_process(1.0 / 60.0)
	print("Headless: update 180 enemies = %.3f ms" % ((Time.get_ticks_usec() - start) / 1000.0))
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: final rush, special choices, offscreen tracking and attack upgrades")
	quit(1 if failures else 0)
