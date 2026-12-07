extends SceneTree
const Main = preload("res://scenes/main.tscn")
var failures := 0
func check(condition: bool, label: String) -> void:
	if not condition:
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
	game.player.invulnerability_remaining = 9999
	game.player.global_position = Vector2(318, -200)
	game.arena.rebuild_field(game.arena.nearest_open_index(game.player.global_position))
	game.spawner.spawn_enemy(Vector2(240, -200), "normal")
	var enemy = game.enemies.get_child(0)
	Engine.time_scale = 5.0
	for i in range(80):
		await physics_frame
	Engine.time_scale = 1.0
	var distance: float = enemy.global_position.distance_to(game.player.global_position)
	print("wall-side pursuit distance: %.2f px" % distance)
	check(distance <= 21.0, "enemy reaches player against wall")
	for rect in game.arena.OBSTACLES:
		var center: Vector2 = rect.get_center()
		var cases := [
			[Vector2(center.x, rect.position.y - 12), Vector2(center.x, rect.position.y - 90)],
			[Vector2(center.x, rect.end.y + 12), Vector2(center.x, rect.end.y + 90)],
			[Vector2(rect.position.x - 12, center.y), Vector2(rect.position.x - 90, center.y)],
			[Vector2(rect.end.x + 12, center.y), Vector2(rect.end.x + 90, center.y)],
			[rect.position - Vector2(12, 12), rect.position - Vector2(70, 70)],
			[Vector2(rect.end.x + 12, rect.position.y - 12), Vector2(rect.end.x + 70, rect.position.y - 70)],
			[Vector2(rect.position.x - 12, rect.end.y + 12), Vector2(rect.position.x - 70, rect.end.y + 70)],
			[rect.end + Vector2(12, 12), rect.end + Vector2(70, 70)],
		]
		for pair in cases:
			var valid := true
			for other in game.arena.OBSTACLES:
				if other.grow(11).has_point(pair[0]) or other.grow(11).has_point(pair[1]):
					valid = false
			var bounds := Rect2(game.arena.ORIGIN, Vector2(game.arena.WIDTH, game.arena.HEIGHT) * game.arena.CELL).grow(-15)
			if not bounds.has_point(pair[0]) or not bounds.has_point(pair[1]):
				valid = false
			if valid:
				check(game.arena.has_clear_path(pair[1], pair[0]), "unobstructed wall-side approach")
				game.player.global_position = pair[0]
				enemy.global_position = pair[1]
				game.arena.rebuild_field(game.arena.nearest_open_index(pair[0]))
				Engine.time_scale = 5.0
				var closest := INF
				for tick in range(24):
					await physics_frame
					closest = minf(closest, enemy.global_position.distance_to(game.player.global_position))
				Engine.time_scale = 1.0
				check(closest <= 21.0, "approach near obstacle at %s" % str(pair[0]))
	game.reset_game()
	await physics_frame
	game.player.global_position = Vector2(318, -200)
	game.player.invulnerability_remaining = 9999.0
	game.arena.rebuild_field(game.arena.nearest_open_index(game.player.global_position))
	for kind in ["normal", "fast", "tank", "exploder", "charger"]:
		game.spawner.spawn_enemy(Vector2(800, -200), kind)
	var minimums := [INF, INF, INF, INF, INF]
	Engine.time_scale = 5.0
	for tick in range(240):
		await physics_frame
		for i in range(5):
			minimums[i] = minf(minimums[i], game.enemies.get_child(i).global_position.distance_to(game.player.global_position))
	Engine.time_scale = 1.0
	for i in range(5):
		check(minimums[i] <= 24.0, "enemy type %d approaches player around wall: %.1f" % [i, minimums[i]])
	game.reset_game()
	await physics_frame
	var edge_cases := [[Vector2(1268, 0), Vector2(1168, 0)], [Vector2(-1268, 0), Vector2(-1168, 0)], [Vector2(0, 948), Vector2(0, 848)], [Vector2(0, -948), Vector2(0, -848)]]
	game.spawner.spawn_enemy(Vector2.ZERO, "normal")
	var boundary_enemy = game.enemies.get_child(0)
	for pair in edge_cases:
		game.player.global_position = pair[0]
		boundary_enemy.global_position = pair[1]
		game.player.invulnerability_remaining = 9999
		game.arena.rebuild_field(game.arena.nearest_open_index(pair[0]))
		Engine.time_scale = 5.0
		var closest := INF
		for tick in range(30):
			await physics_frame
			closest = minf(closest, boundary_enemy.global_position.distance_to(game.player.global_position))
		Engine.time_scale = 1.0
		check(closest <= 21.0, "boundary approach at %s" % str(pair[0]))
	game.reset_game()
	await physics_frame
	game.player.global_position = Vector2(318, -200)
	game.player.invulnerability_remaining = 9999
	game.arena.rebuild_field(game.arena.nearest_open_index(game.player.global_position))
	for i in range(100):
		game.spawner.spawn_enemy(Vector2(240, -200), "normal")
	Engine.time_scale = 5.0
	for tick in range(35):
		await physics_frame
	Engine.time_scale = 1.0
	var close_count := 0
	for foe in game.enemies.get_children():
		if foe.global_position.distance_to(game.player.global_position) <= 21.0:
			close_count += 1
	check(close_count == 100 and game.spawner.living_count() == 100, "100 enemies approach wall-side player without disappearing")
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: wall-side pursuit")
	quit(1 if failures else 0)
