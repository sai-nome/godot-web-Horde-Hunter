extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = preload("res://scenes/main.tscn").instantiate()
	game.skip_title_for_tests = true
	root.add_child(game)
	await process_frame
	game.spawner.set_process(false)
	game.difficulty.elapsed = 9.9
	game.attack.cooldown_duration = 8.0
	game.attack.cooldown_remaining = 4.0
	game.update_hud()
	var ok: bool = game.hud.cooldown_label.visible and is_equal_approx(game.hud.cooldown_bar.value, 0.5)
	game.difficulty.elapsed = 10.0
	game.attack.cooldown_remaining = 0.0
	game.update_hud()
	ok = ok and not game.hud.cooldown_label.visible and is_equal_approx(game.hud.cooldown_bar.value, 1.0)
	game.attack.cooldown_duration = 4.8
	game.attack.cooldown_remaining = 2.4
	game.update_hud()
	ok = ok and is_equal_approx(game.hud.cooldown_bar.value, 0.5)
	game.reset_game()
	ok = ok and game.hud.cooldown_label.visible and is_equal_approx(game.hud.cooldown_bar.value, 1.0)
	game.queue_free()
	await process_frame
	if ok:
		print("PASS: attack hint timeout, cooldown bar, upgrades and reset")
	else:
		printerr("FAIL: attack hint or cooldown bar")
	quit(0 if ok else 1)
