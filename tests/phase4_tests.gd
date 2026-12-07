extends SceneTree
const Main = preload("res://scenes/main.tscn")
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
	for x in [70, 160, 250]:
		game.spawner.spawn_enemy(Vector2(x, 0), "exploder")
	game.spawner.spawn_enemy(Vector2(220, 0), "tank")
	for i in range(10):
		game.spawner.spawn_enemy(Vector2(320, i), "normal")
	var exploders: Array = game.enemies.get_children().slice(0, 3)
	game.perform_attack()
	check(game.player.hp == 100, "explosions do not damage player")
	check(game.total_kills == 14 and game.score.last_kills == 14, "direct and chain deaths counted once")
	check(game.attack.chain_kills == 13 and game.attack.last_explosions.size() == 3, "explosion chain ends and each explodes once")
	check(game.score.total_score == 225 and game.score.last_multiplier == 1.5, "chain base score and multiplier")
	check(game.progress.level == 2 and is_equal_approx(game.progress.experience, 5.75), "experience once per death including tank and 10 kill bonus")
	for enemy in exploders:
		check(enemy.explosion_processed and not enemy.take_damage(100), "exploder cannot explode twice")
	game.reset_game()
	await process_frame
	game.spawner.spawn_enemy(Vector2(40, 0), "tank")
	game.perform_attack()
	check(game.attack.last_hits == 1 and game.total_kills == 0, "nonlethal tank damage is registered as a hit")
	game.reset_game()
	await process_frame
	game.spawner.spawn_enemy(Vector2(160, 0), "charger")
	var charger = game.enemies.get_child(0)
	check(charger.hp == 60 and charger.speed == 110 and charger.base_score == 15, "charger stats")
	charger._physics_process(0.1)
	check(charger.charger_state == charger.ChargerState.WINDUP and charger.global_position == Vector2(160, 0), "charger winds up within range")
	var direction: Vector2 = charger.dash_direction
	game.player.global_position = Vector2(0, 100)
	charger._physics_process(0.5)
	check(charger.charger_state == charger.ChargerState.DASH and charger.dash_direction == direction, "dash direction remains fixed")
	charger._physics_process(0.35)
	check(charger.global_position.distance_to(Vector2(48, 0)) < 0.01 and charger.charger_state == charger.ChargerState.RECOVERY, "dash is straight and player can move away")
	charger._physics_process(0.4)
	check(charger.charger_state == charger.ChargerState.CHASE and charger.dash_cooldown > 2.5, "recovery and cooldown")
	game.player.global_position = Vector2.ZERO
	charger.global_position = Vector2.ZERO
	charger.charger_state = charger.ChargerState.DASH
	charger.dash_hit_player = false
	game._physics_process(0.0)
	check(game.player.hp == 85 and game.player.invulnerability_remaining > 0.0, "dash contact deals 15 with invulnerability")
	game._physics_process(0.0)
	check(game.player.hp == 85, "invulnerability prevents repeated damage")
	game.player.invulnerability_remaining = 0.0
	game._physics_process(0.0)
	check(game.player.hp == 85, "same dash cannot hit twice")
	charger.charger_state = charger.ChargerState.WINDUP
	charger.state_remaining = 0.6
	game.progress.pending_choices = 1
	game.show_next_upgrade()
	var before: float = charger.state_remaining
	await create_timer(0.1, true).timeout
	check(charger.state_remaining == before, "charger stops during upgrade pause")
	game.hud.retry_requested.emit()
	await process_frame
	check(not paused and game.spawner.living_count() == 0 and game.player.hp == 100 and game.total_kills == 0 and game.attack.last_explosions.is_empty(), "retry resets special enemies and attack state")
	for i in range(140):
		game.spawner.spawn_enemy(Vector2(50 + (i % 20) * 8, (i / 20) * 8), "exploder")
	var start := Time.get_ticks_usec()
	game.perform_attack()
	var duration_ms := (Time.get_ticks_usec() - start) / 1000.0
	check(game.total_kills == 140 and game.attack.last_explosions.size() == 140, "140 exploder chain terminates")
	print("Headless: resolve 140 exploders and create effects = %.3f ms" % duration_ms)
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: explosions, chain scoring, charger, pause and retry")
	quit(1 if failures else 0)
