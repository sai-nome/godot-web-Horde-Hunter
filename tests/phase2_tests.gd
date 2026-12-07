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
	await process_frame
	game.spawner.set_process(false)
	check(game.spawner.spawn_interval == 0.5 and game.spawner.enemies_per_batch == 5 and game.spawner.max_enemies == 100 and game.spawner.min_distance == 200.0 and game.spawner.max_distance == 350.0, "Phase 1 spawn settings")
	game.spawner.spawn_enemy(Vector2.ZERO)
	game.spawner.spawn_enemy(Vector2.ZERO)
	game._physics_process(0.0)
	check(game.player.hp == 90, "simultaneous contact causes only 10 damage")
	game._physics_process(0.0)
	check(game.player.hp == 90, "invulnerability blocks contact")
	game.player._physics_process(0.99)
	game._physics_process(0.0)
	check(game.player.hp == 90, "invulnerability lasts one second")
	game.player._physics_process(0.02)
	game._physics_process(0.0)
	check(game.player.hp == 80, "continued contact damages again")
	for enemy in game.enemies.get_children():
		enemy.global_position = Vector2(200, 200)
	game.player._physics_process(1.1)
	game._physics_process(0.0)
	check(game.player.hp == 80, "separation stops contact damage")
	game.reset_game()
	await process_frame
	for i in range(30):
		game.spawner.spawn_enemy(Vector2(10, 0))
	game.perform_attack()
	check(game.total_kills == 30 and game.score.total_score == 750, "kills and score")
	check(game.progress.level == 3 and game.progress.pending_choices == 2 and is_equal_approx(game.progress.experience, 8.0), "multiple levels and overflow with 30 kill bonus")
	game.show_next_upgrade()
	check(paused and game.selecting_upgrade and game.hud.overlay.visible, "upgrade pauses tree")
	check(game.current_choices.size() == 3 and game.current_choices.duplicate().all(func(id): return game.current_choices.count(id) == 1), "three unique upgrade choices")
	var before_time: float = game.survival_time
	var before_cooldown: float = game.attack.cooldown_remaining
	var before_invulnerability: float = game.player.invulnerability_remaining
	var timer := create_timer(0.1, true)
	await timer.timeout
	check(game.survival_time == before_time and game.attack.cooldown_remaining == before_cooldown and game.player.invulnerability_remaining == before_invulnerability, "paused clocks remain frozen")
	var first: String = game.current_choices[0]
	var first_button: Button = game.hud.dialog.get_node("SkillCards").get_child(0)
	first_button.pressed.emit()
	check(paused and game.progress.pending_choices == 1, "second selection remains paused")
	check(first == "heal" or game.progress.ranks[first] == 1, "upgrade button applies its displayed choice")
	check(game.hud.menu_state == "upgrade_transition" and not game.selecting_upgrade, "level progress animation precedes next choice")
	check(not game.hud.overlay.visible and game.hud.exp_bar.value == 0 and game.hud.exp_bar.max_value == 15.0, "transition uses the existing experience bar")
	game.toggle_pause()
	check(paused and game.state == "LEVEL_UP", "pause input cannot interrupt the transition")
	await create_timer(0.35, true).timeout
	check(paused and game.hud.exp_bar.value > 0 and game.hud.exp_bar.value < game.hud.exp_bar.max_value, "existing experience bar animates while the game is paused")
	await create_timer(0.65, true).timeout
	check(paused and game.selecting_upgrade and game.current_choices.size() == 3, "next choice appears after progress animation")
	game.select_upgrade(game.current_choices[0])
	check(not paused and not game.selecting_upgrade and game.progress.pending_choices == 0, "selection resumes game")
	game.reset_game()
	game.progress.award(30)
	game.show_next_upgrade()
	game.select_upgrade(game.current_choices[0])
	check(game.hud.menu_state == "upgrade_transition", "retry test starts during transition")
	game.reset_game()
	await create_timer(1.0, true).timeout
	check(not paused and not game.hud.overlay.visible and game.progress.pending_choices == 0, "reset cancels transition without reopening choices")
	for id in ["speed", "radius", "cooldown", "vitality", "experience"]:
		game.progress.pending_choices = 1
		game.selecting_upgrade = true
		game.current_choices = [id]
		game.select_upgrade(id)
	check(is_equal_approx(game.player.speed, 194.4) and is_equal_approx(game.player.attack_radius, 88.0) and is_equal_approx(game.attack.cooldown_duration, 7.36), "upgrade stat effects")
	check(game.player.max_hp == 120 and game.player.hp == 120, "vitality heals and increases maximum")
	game.progress.award(3)
	check(is_equal_approx(game.progress.experience, 3.3), "fractional experience retained")
	game.player.hp = 100
	game.progress.pending_choices = 1
	game.selecting_upgrade = true
	game.current_choices = ["heal"]
	game.select_upgrade("heal")
	check(game.player.hp == 120 and game.player.max_hp == 120, "healing is capped")
	for id in game.progress.ranks:
		game.progress.ranks[id] = 5
	check(game.progress.candidates(120, 120).is_empty(), "capped upgrades and full health excluded")
	check(game.progress.candidates(100, 120) == ["heal"], "only eligible healing offered")
	game.player.invulnerability_remaining = 0.0
	game.player.take_damage(1000)
	check(game.player.hp == 0 and game.game_over and paused and game.hud.overlay.visible, "game over at zero")
	game.hud.retry_requested.emit()
	check(not paused and not game.game_over and game.player.hp == 100 and game.player.max_hp == 100 and game.player.speed == 180.0 and game.player.attack_radius == 80.0 and game.attack.cooldown_duration == 8.0 and game.progress.level == 1 and game.progress.experience == 0 and game.total_kills == 0 and game.survival_time == 0.0 and game.player.invulnerability_remaining == 0.0, "retry resets state")
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: contact, progression, pause, upgrades, game over and retry")
	quit(1 if failures else 0)
