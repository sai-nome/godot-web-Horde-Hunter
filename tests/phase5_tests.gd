extends SceneTree
const Main = preload("res://scenes/main.tscn")
const HighScore = preload("res://scripts/high_score.gd")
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
	game.player.global_position = Vector2(290, -200)
	var collision = game.player.move_and_collide(Vector2(100, 0))
	check(collision != null and game.player.global_position.x < 330, "player cannot cross wall")
	check(not game.arena.is_spawn_valid(Vector2(450, -200), Vector2.ZERO), "wall spawn rejected")
	check(not game.arena.is_spawn_valid(Vector2(1279, 0), Vector2(1000, 0)), "boundary-overlapping spawn rejected")
	check(game.arena.is_spawn_valid(Vector2(500, 0), Vector2.ZERO), "corridor spawn is reachable")
	var rebuild_start := Time.get_ticks_usec()
	game.arena.rebuild_field(game.arena.nearest_open_index(Vector2(760, -200)))
	print("Headless: rebuild shared flow field = %.3f ms" % ((Time.get_ticks_usec() - rebuild_start) / 1000.0))
	game.player.global_position = Vector2(760, -200)
	game.arena.rebuild_field(game.arena.nearest_open_index(game.player.global_position))
	game.spawner.spawn_enemy(Vector2(270, -200), "normal")
	var pursuer = game.enemies.get_child(0)
	var starting_distance: float = pursuer.global_position.distance_to(game.player.global_position)
	var crossed_wall := false
	Engine.time_scale = 5.0
	for i in range(220):
		await physics_frame
		if Rect2(330, -280, 400, 180).has_point(pursuer.global_position):
			crossed_wall = true
	Engine.time_scale = 1.0
	check(not crossed_wall and pursuer.global_position.x > 730.0 and pursuer.global_position.distance_to(game.player.global_position) < starting_distance, "enemy navigates around wall without crossing")
	game.reset_game()
	await physics_frame
	game.player.global_position = Vector2(350, 0)
	game.arena.rebuild_field(game.arena.nearest_open_index(game.player.global_position))
	for i in range(20):
		game.spawner.spawn_batch(5)
	for spawned in game.enemies.get_children():
		check(game.arena.is_spawn_valid(spawned.global_position, game.player.global_position), "spawns near terrain are reachable and clear")
	game.reset_game()
	await physics_frame
	game.player.global_position = Vector2(760, -200)
	game.spawner.spawn_enemy(Vector2(280, -200), "charger")
	var charger = game.enemies.get_child(0)
	charger.charger_state = charger.ChargerState.DASH
	charger.state_remaining = 0.35
	charger.dash_direction = Vector2.RIGHT
	charger._physics_process(0.35)
	check(charger.global_position.x < 330.0 and charger.charger_state == charger.ChargerState.RECOVERY, "charger stops at wall")
	game.reset_game()
	await physics_frame
	game.player.global_position = Vector2(230, -200)
	game.spawner.spawn_enemy(Vector2(300, -200), "exploder")
	game.spawner.spawn_enemy(Vector2(300, -110), "normal")
	game.perform_attack()
	check(game.total_kills == 2 and game.attack.chain_kills == 1, "explosion chain near wall")
	game.reset_game()
	await physics_frame
	game.difficulty.tick(299.0)
	game.progress.pending_choices = 1
	game.show_next_upgrade()
	await create_timer(0.1, true).timeout
	check(game.difficulty.elapsed == 299.0, "score attack timer stops during upgrade")
	game.select_upgrade(game.current_choices[0])
	game.reset_game()
	game.difficulty.tick(299.99)
	game.score.total_score = 123
	game._process(0.02)
	check(game.game_over and paused and game.survival_time == 300.0 and game.hud.dialog.get_child(0).text.begins_with(TranslationServer.translate("time_up")), "time up at 300")
	check(game.hud.dialog.get_child(0).text.contains(TranslationServer.translate("score") + "  123"), "result displays score")
	game.reset_game()
	game.difficulty.tick(300.0)
	game.player.hp = 0
	game._process(0.0)
	check(game.hud.dialog.get_child(0).text.begins_with(TranslationServer.translate("game_over")), "zero HP takes precedence")
	game.reset_game()
	check(not paused and game.difficulty.elapsed == 0 and game.max_chain_explosions == 0 and game.player.hp == 100, "retry resets time and stats")
	var score_path := "res://tests/phase5_score_%d.cfg" % Time.get_ticks_usec()
	var saved = HighScore.new()
	saved.path = score_path
	check(saved.record(421), "save high score")
	var loaded = HighScore.new()
	loaded.path = score_path
	loaded.load_score()
	check(loaded.best == 421, "load saved high score")
	loaded.record(100)
	check(loaded.best == 421, "lower score does not replace best")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(score_path))
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: terrain, navigation, spawn, dash collision, timeout, retry and high score")
	quit(1 if failures else 0)
